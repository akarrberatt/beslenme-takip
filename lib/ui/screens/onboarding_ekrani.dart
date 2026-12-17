import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../../data/settings_repository.dart';
import '../providers/ui_providers.dart';
import '../strings.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/hedef_elle_sheet.dart';
import '../widgets/su_hedefi_diyalogu.dart';

/// Aynı üç adımlı akış üç yerde kullanılır.
enum OnboardingMode {
  /// İlk açılış: 3 adım, bitince Bugün.
  create,

  /// Ayarlar → Profili düzenle: yalnız 1. adım, Kaydet ile geri.
  editProfile,

  /// Ayarlar → Hedefi değiştir: 2. ve 3. adım, bitince geri.
  editGoal,
}

class OnboardingEkrani extends ConsumerStatefulWidget {
  const OnboardingEkrani({super.key, this.mode = OnboardingMode.create});
  final OnboardingMode mode;

  @override
  ConsumerState<OnboardingEkrani> createState() => _OnboardingEkraniState();
}

class _OnboardingEkraniState extends ConsumerState<OnboardingEkrani> {
  final _yas = TextEditingController();
  final _boy = TextEditingController();
  final _kilo = TextEditingController();

  late int _step;
  Sex? _sex;
  ActivityLevel _activity = ActivityLevel.moderate;
  Goal _goal = Goal.maintain;
  MacroSplit _split = MacroSplit.standard;

  /// Elle ayarlanmış hedef (null = otomatik). Profil yalnız son adımda kaydedilir.
  ManualGoal? _manual;

  /// 2. adımdan sonra kurulan taslak profil; 3. adımdaki hedef bundan hesaplanır.
  UserProfile? _taslak;

  final _yasOdak = FocusNode();
  final _boyOdak = FocusNode();
  final _kiloOdak = FocusNode();

  /// Odağı bırakılmış (blur) alanlar: boşsa satır içi zorunlu-alan hatası görünür.
  final Set<TextEditingController> _dokunulan = {};

  String? _yasHata;
  String? _boyHata;
  String? _kiloHata;
  String? _sexHata;
  String? _genelHata;
  bool _busy = false;

  bool get _create => widget.mode == OnboardingMode.create;

  @override
  void initState() {
    super.initState();
    _step = widget.mode == OnboardingMode.editGoal ? 2 : 1;
    final p = ref.read(profileProvider);
    if (p != null) {
      _sex = p.sex;
      _yas.text = '${p.ageAt(DateTime.now())}';
      _boy.text = fieldNum(p.heightCm);
      _kilo.text = fieldNum(p.weightKg);
      _activity = p.activity;
      _goal = p.goal;
      _split = p.macroSplit;
      _manual = p.manualGoal;
    }
    for (final (c, f) in [
      (_yas, _yasOdak),
      (_boy, _boyOdak),
      (_kilo, _kiloOdak),
    ]) {
      f.addListener(() {
        if (!f.hasFocus && mounted) setState(() => _dokunulan.add(c));
      });
    }
  }

  @override
  void dispose() {
    _yas.dispose();
    _boy.dispose();
    _kilo.dispose();
    _yasOdak.dispose();
    _boyOdak.dispose();
    _kiloOdak.dispose();
    super.dispose();
  }

  /// Boş / negatif / sayı olmayan girdi için satır içi hata (yoksa null).
  String? _sayiHata(TextEditingController c, double? v) {
    final t = c.text.trim();
    if (t.isEmpty) return S.fieldRequired;
    if (t.startsWith('-')) return S.negativeNotAllowed;
    if (v == null) return S.fieldNumber;
    return null;
  }

  /// Cinsiyet değişince alt sınır değişir; elle hedef sınırın altında kalmasın.
  ManualGoal? _manualUyarla(Sex sex) {
    final m = _manual;
    if (m == null) return null;
    final floor = CalorieCalculator.floorFor(sex);
    return m.kcal < floor ? m.copyWith(kcal: floor) : m;
  }

  /// Zorunlu alanlar dolu mu? (Devam düğmesi bunu bekler.)
  bool get _adim1Dolu =>
      _sex != null &&
      _yas.text.trim().isNotEmpty &&
      _boy.text.trim().isNotEmpty &&
      _kilo.text.trim().isNotEmpty;

  /// Girdilerden profil kurar; hata varsa alan mesajlarını doldurur ve null döner.
  UserProfile? _profilKur() {
    String? yasH, boyH, kiloH, sexH;
    final yas = parseNum(_yas.text);
    final boy = parseNum(_boy.text);
    final kilo = parseNum(_kilo.text);
    if (_sex == null) sexH = S.sexRequired;
    yasH = _sayiHata(_yas, yas);
    boyH = _sayiHata(_boy, boy);
    kiloH = _sayiHata(_kilo, kilo);
    if (sexH == null && yas != null && boy != null && kilo != null) {
      final profile = UserProfile(
        sex: _sex!,
        birthYear: DateTime.now().year - yas.round(),
        heightCm: boy,
        weightKg: kilo,
        activity: _activity,
        goal: _goal,
        macroSplit: _split,
        manualGoal: _manualUyarla(_sex!),
      );
      final errors = profile.validate();
      if (errors.isEmpty && yas == yas.roundToDouble()) {
        setState(() {
          _yasHata = _boyHata = _kiloHata = _sexHata = null;
        });
        return profile;
      }
      yasH ??=
          errors['birthYear'] ??
          (yas != yas.roundToDouble() ? S.fieldNumber : null);
      boyH ??= errors['heightCm'];
      kiloH ??= errors['weightKg'];
    }
    setState(() {
      _yasHata = yasH;
      _boyHata = boyH;
      _kiloHata = kiloH;
      _sexHata = sexH;
    });
    return null;
  }

  Future<bool> _kaydet(UserProfile profile) async {
    setState(() {
      _busy = true;
      _genelHata = null;
    });
    try {
      if (_create) {
        // Profil kaydedilince yönlendirici /bugun'a atlamasın: akış bitene dek bekle.
        ref.read(onboardingActiveProvider.notifier).set(true);
      }
      await ref.read(profileProvider.notifier).save(profile);
      return true;
    } on ValidationException catch (e) {
      if (mounted) {
        setState(() {
          _yasHata = e.errors['birthYear'];
          _boyHata = e.errors['heightCm'];
          _kiloHata = e.errors['weightKg'];
          _genelHata =
              (_yasHata ?? _boyHata ?? _kiloHata) == null ? S.saveFailed : null;
          _step = 1;
        });
      }
      return false;
    } catch (_) {
      if (mounted) setState(() => _genelHata = S.saveFailed);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _devam() async {
    if (_busy) return;
    switch (_step) {
      case 1:
        final p = _profilKur();
        if (p == null) return;
        if (widget.mode == OnboardingMode.editProfile) {
          if (await _kaydet(p) && mounted) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(const SnackBar(content: Text(S.profileSaved)));
            context.pop();
          }
          return;
        }
        setState(() => _step = 2);
      case 2:
        final p = _profilKur();
        if (p == null) {
          setState(() => _step = 1);
          return;
        }
        // Profil burada KAYDEDİLMEZ (B7): yalnız son adımdaki Başla/Tamam'da.
        setState(() {
          _taslak = p;
          _step = 3;
        });
      case 3:
        final taslak = _taslak;
        if (taslak == null) {
          setState(() => _step = 1);
          return;
        }
        final ok = await _kaydet(taslak);
        if (_create) ref.read(onboardingActiveProvider.notifier).set(false);
        if (!ok || !mounted) return;
        if (_create) {
          context.go('/bugun');
        } else {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(const SnackBar(content: Text(S.goalSaved)));
          context.pop();
        }
    }
  }

  void _geri() {
    if (_step > 1 && !(widget.mode == OnboardingMode.editGoal && _step == 2)) {
      // Geri dönüşte hiçbir şey kaydedilmemiştir; Hesapla taslağı yeniden kurar.
      setState(() => _step--);
    } else if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final toplamAdim = 3;
    final geriGoster = _step > 1 || context.canPop();

    final baslik = switch (_step) {
      1 =>
        widget.mode == OnboardingMode.editProfile ? S.editProfile : S.onbTitle1,
      2 => S.onbTitle2,
      _ => S.onbTitle3,
    };

    final devamMetni = switch (_step) {
      1 => widget.mode == OnboardingMode.editProfile ? S.save : S.next,
      2 => S.calculate,
      _ => _create ? S.start : S.ok,
    };

    return PopScope(
      canPop:
          _step == 1 || widget.mode == OnboardingMode.editGoal && _step == 2,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _geri();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: baslikBosluk(context, geri: geriGoster),
          leading:
              geriGoster
                  ? IconButton(
                    tooltip: S.back,
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: _geri,
                  )
                  : null,
          automaticallyImplyLeading: false,
          title: Text(S.stepOf(_step)),
        ),
        body: ContentWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: _step / toplamAdim),
                  duration: sure(context, const Duration(milliseconds: 250)),
                  curve: Curves.easeInOut,
                  builder:
                      (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        semanticsLabel: S.stepOf(_step),
                      ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: AnimatedSwitcher(
                    duration: sure(context, const Duration(milliseconds: 250)),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(baslik, style: tt.headlineSmall),
                          ),
                          const SizedBox(height: 16),
                          if (_step == 1) _adim1(context),
                          if (_step == 2) _adim2(context),
                          if (_step == 3) _adim3(context),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_genelHata != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _genelHata!,
                    style: tt.bodyMedium?.copyWith(color: cs.error),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed:
                        _busy || (_step == 1 && !_adim1Dolu) ? null : _devam,
                    child: Text(devamMetni),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _adim1(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.sex, style: tt.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<Sex>(
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          segments: [
            for (final s in Sex.values)
              ButtonSegment(value: s, label: Text(s.label)),
          ],
          selected: {if (_sex != null) _sex!},
          onSelectionChanged:
              (v) => setState(() {
                _sex = v.isEmpty ? null : v.first;
                _sexHata = null;
              }),
        ),
        const SizedBox(height: 4),
        if (_sexHata != null)
          Text(_sexHata!, style: tt.bodyMedium?.copyWith(color: cs.error))
        else
          Text(
            S.onbSexHint,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        const SizedBox(height: 16),
        _alan(_yas, S.age, S.ageSuffix, _yasHata, _yasOdak, digitsOnly: true),
        const SizedBox(height: 16),
        _alan(_boy, S.height, S.heightSuffix, _boyHata, _boyOdak),
        const SizedBox(height: 16),
        _alan(_kilo, S.weight, S.weightSuffix, _kiloHata, _kiloOdak),
      ],
    );
  }

  Widget _alan(
    TextEditingController c,
    String etiket,
    String sonek,
    String? hata,
    FocusNode odak, {
    bool digitsOnly = false,
  }) {
    // Odak bırakıldığında boş zorunlu alan satır içi hata gösterir (blur).
    final gorunenHata =
        hata ??
        (c.text.trim().startsWith('-')
            ? S.negativeNotAllowed
            : (_dokunulan.contains(c) && c.text.trim().isEmpty
                ? S.fieldRequired
                : null));
    return TextField(
      controller: c,
      focusNode: odak,
      keyboardType: TextInputType.numberWithOptions(decimal: !digitsOnly),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          digitsOnly ? RegExp(r'[0-9\-]') : RegExp(r'[0-9.,\-]'),
        ),
      ],
      onChanged:
          (_) => setState(() {
            _yasHata = _boyHata = _kiloHata = null;
            _genelHata = null;
          }),
      decoration: InputDecoration(
        labelText: etiket,
        suffixText: sonek,
        errorText: gorunenHata,
        errorMaxLines: 2,
      ),
    );
  }

  Widget _adim2(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.activity, style: tt.titleSmall),
        const SizedBox(height: 8),
        Column(
          children: [
            for (final a in ActivityLevel.values)
              RadioListTile<ActivityLevel>(
                value: a,
                groupValue: _activity,
                onChanged: (v) => setState(() => _activity = v ?? _activity),
                contentPadding: EdgeInsets.zero,
                title: Text(a.label),
                subtitle: Text(a.description),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(S.goal, style: tt.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<Goal>(
          showSelectedIcon: false,
          segments: [
            for (final g in Goal.values)
              ButtonSegment(value: g, label: Text(g.label)),
          ],
          selected: {_goal},
          onSelectionChanged: (v) => setState(() => _goal = v.first),
        ),
      ],
    );
  }

  Future<void> _elleAyarla(UserProfile taslak) async {
    final auto = CalorieCalculator.plan(taslak.copyWith(clearManualGoal: true));
    final sonuc = await showManualGoalSheet(
      context,
      sex: taslak.sex,
      autoKcal: auto.targetKcal,
      initial:
          taslak.manualGoal ??
          ManualGoal(kcal: auto.targetKcal, split: taslak.macroSplit),
      isManual: taslak.manualGoal != null,
    );
    if (sonuc == null || !mounted) return;
    setState(() {
      _manual = sonuc.goal;
      _taslak =
          sonuc.goal == null
              ? taslak.copyWith(clearManualGoal: true)
              : taslak.copyWith(manualGoal: sonuc.goal);
    });
  }

  Widget _adim3(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final br = context.besin;
    final taslak = _taslak;
    if (taslak == null) {
      return const InfoBand(text: '${S.noPlanTitle}. ${S.noPlanBody}');
    }
    final plan = CalorieCalculator.plan(taslak);
    final split = plan.isManual ? taslak.manualGoal!.split : taslak.macroSplit;
    final suHedefi = ref.watch(waterGoalProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          S.estimatedDaily,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        // Büyük sayı + birim dar ekranda (360 dp, 4 hane) taşmasın: gerekirse küçülür.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              AnimatedNumber(
                value: plan.targetKcal.toDouble(),
                milliseconds: 600,
                style: tt.displayMedium!.copyWith(color: cs.primary),
              ),
              const SizedBox(width: 8),
              Text(S.kcal, style: tt.titleLarge),
            ],
          ),
        ),
        if (plan.isManual) ...[
          const SizedBox(height: 8),
          const Chip(
            avatar: Icon(Icons.tune_rounded, size: 18),
            label: Text(S.manualBadge),
          ),
        ],
        if (plan.floorApplied) ...[
          const SizedBox(height: 8),
          const InfoBand(text: S.floorNote),
        ],
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MakroKarti(
                S.protein,
                plan.macros.proteinG,
                split.proteinPct,
                br.protein,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MakroKarti(
                S.carbs,
                plan.macros.carbsG,
                split.carbsPct,
                br.karb,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MakroKarti(S.fat, plan.macros.fatG, split.fatPct, br.yag),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.water_drop_rounded, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(S.waterRow(fmtInt(suHedefi)), style: tt.bodyLarge),
            ),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => suHedefiDegistir(context, ref),
              child: const Text(S.change),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => _elleAyarla(taslak),
              icon: const Icon(Icons.tune_rounded),
              label: const Text(S.manualGoal),
            ),
            if (plan.isManual)
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed:
                    () => setState(() {
                      _manual = null;
                      _taslak = taslak.copyWith(clearManualGoal: true);
                    }),
                child: const Text(S.backToAuto),
              ),
          ],
        ),
        const SizedBox(height: 16),
        InfoBand(text: S.disclaimerShort),
      ],
    );
  }
}

/// Maketteki üç makro kartı: renk şeridi + etiket + gram + yüzde.
class _MakroKarti extends StatelessWidget {
  const _MakroKarti(this.ad, this.gram, this.yuzde, this.renk);
  final String ad;
  final double gram;
  final int yuzde;
  final Color renk;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: '$ad ${fmtInt(gram)} gram, yüzde $yuzde',
      child: ExcludeSemantics(
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 4, color: renk),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // "Karbonhidrat" 360 dp'de kesilmesin: gerekirse küçülür.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        ad,
                        style: tt.labelMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${fmtInt(gram)} g', style: tt.titleLarge),
                    Text(
                      '%$yuzde',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
