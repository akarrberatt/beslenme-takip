import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/settings_repository.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import '../widgets/common.dart';
import '../widgets/hedef_elle_sheet.dart';
import '../widgets/su_hedefi_diyalogu.dart';

class AyarlarEkrani extends ConsumerStatefulWidget {
  const AyarlarEkrani({super.key});

  @override
  ConsumerState<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends ConsumerState<AyarlarEkrani> {
  bool _disaAktariliyor = false;

  Future<bool> _yedekle() async {
    setState(() => _disaAktariliyor = true);
    try {
      final json = ref.read(dataActionsProvider).exportJson();
      await Clipboard.setData(ClipboardData(text: json));
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted) setState(() => _disaAktariliyor = false);
    }
  }

  Future<void> _disaAktar() async {
    final ok = await _yedekle();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(ok ? S.exportCopied : S.exportFailed),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  Future<void> _suHedefi() => suHedefiDegistir(context, ref);

  Future<void> _elleHedef() async {
    final profile = ref.read(profileProvider);
    if (profile == null) return;
    final auto = CalorieCalculator.plan(
      profile.copyWith(clearManualGoal: true),
    );
    final sonuc = await showManualGoalSheet(
      context,
      sex: profile.sex,
      autoKcal: auto.targetKcal,
      initial:
          profile.manualGoal ??
          ManualGoal(kcal: auto.targetKcal, split: profile.macroSplit),
      isManual: profile.manualGoal != null,
    );
    if (sonuc == null || !mounted) return;
    await ref.read(profileProvider.notifier).setManualGoal(sonuc.goal);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(sonuc.goal == null ? S.goalAutoRestored : S.goalSaved),
        ),
      );
  }

  Future<void> _sifirla() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => _SifirlaDiyalogu(onYedekle: _yedekle),
    );
    if (onay != true || !mounted) return;
    // Profil silinince yönlendirici ilk açılış ekranına döner.
    await ref.read(dataActionsProvider).resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final profile = ref.watch(profileProvider);
    final plan = ref.watch(dailyPlanProvider);
    final suHedefi = ref.watch(waterGoalProvider);
    final tema = ref.watch(themeModeProvider);

    Widget baslik(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Semantics(
        header: true,
        child: Text(t, style: tt.titleSmall?.copyWith(color: cs.primary)),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: baslikBosluk(context),
        title: Semantics(header: true, child: const Text(S.settingsTitle)),
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            baslik(S.secProfile),
            ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.person_rounded),
              title: const Text(S.editProfile),
              subtitle:
                  profile == null
                      ? null
                      : Text(
                        '${profile.ageAt(DateTime.now())} yaş · ${fmtDec(profile.heightCm)} cm · ${fmtDec(profile.weightKg)} kg',
                      ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/profil-duzenle'),
            ),
            baslik(S.secGoal),
            ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.flag_rounded),
              title: const Text(S.changeGoal),
              subtitle:
                  profile == null
                      ? null
                      : Text(
                        plan == null
                            ? profile.goal.label
                            : '${profile.goal.label} · ${fmtInt(plan.targetKcal)} ${S.kcal}',
                      ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/hedef-duzenle'),
            ),
            ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.tune_rounded),
              title: const Text(S.manualGoal),
              subtitle: Text(
                plan == null
                    ? S.manualGoalHint
                    : plan.isManual
                    ? S.manualShort(fmtInt(plan.targetKcal))
                    : S.autoShort,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: profile == null ? null : _elleHedef,
            ),
            ListTile(
              minTileHeight: 64,
              leading: const Icon(Icons.water_drop_rounded),
              title: const Text(S.waterGoal),
              subtitle: Text('${fmtInt(suHedefi)} ml'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _suHedefi,
            ),
            baslik(S.secLook),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.theme, style: tt.bodyLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<AppThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: AppThemeMode.system,
                        label: Text(S.themeSystem),
                      ),
                      ButtonSegment(
                        value: AppThemeMode.light,
                        label: Text(S.themeLight),
                      ),
                      ButtonSegment(
                        value: AppThemeMode.dark,
                        label: Text(S.themeDark),
                      ),
                    ],
                    selected: {tema},
                    onSelectionChanged:
                        (v) =>
                            ref.read(themeModeProvider.notifier).set(v.first),
                  ),
                ],
              ),
            ),
            baslik(S.secData),
            ListTile(
              minTileHeight: 64,
              enabled: !_disaAktariliyor,
              leading:
                  _disaAktariliyor
                      ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.copy_all_rounded),
              title: const Text(S.exportJson),
              subtitle: const Text(S.exportHelp),
              onTap: _disaAktar,
            ),
            ListTile(
              minTileHeight: 64,
              leading: Icon(Icons.delete_forever_rounded, color: cs.error),
              title: Text(S.resetData, style: TextStyle(color: cs.error)),
              onTap: _sifirla,
            ),
            baslik(S.secAbout),
            const ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text(S.importantNote),
              subtitle: Text(S.importantNoteBody),
              isThreeLine: true,
            ),
            const ListTile(
              leading: Icon(Icons.verified_outlined),
              title: Text(S.version),
            ),
          ],
        ),
      ),
    );
  }
}

class _SifirlaDiyalogu extends StatefulWidget {
  const _SifirlaDiyalogu({required this.onYedekle});
  final Future<bool> Function() onYedekle;

  @override
  State<_SifirlaDiyalogu> createState() => _SifirlaDiyaloguState();
}

class _SifirlaDiyaloguState extends State<_SifirlaDiyalogu> {
  bool _anladim = false;
  bool? _yedek;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text(S.resetTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(S.resetBody),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(S.resetConfirmCheck),
              value: _anladim,
              onChanged: (v) => setState(() => _anladim = v ?? false),
            ),
            if (_yedek != null)
              Text(
                _yedek! ? S.exportCopied : S.exportFailed,
                style: tt.bodyMedium?.copyWith(
                  color: _yedek! ? cs.onSurfaceVariant : cs.error,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final ok = await widget.onYedekle();
            if (mounted) setState(() => _yedek = ok);
          },
          child: const Text(S.resetBackupFirst),
        ),
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text(S.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          onPressed: _anladim ? () => Navigator.pop(context, true) : null,
          child: const Text(S.resetYes),
        ),
      ],
    );
  }
}
