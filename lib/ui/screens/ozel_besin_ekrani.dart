import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import '../widgets/common.dart';

/// Özel besin oluştur / düzenle. [editId] doluysa o besin düzenlenir.
/// Kaydedilince kaydedilen [Food] ile kapanır.
class OzelBesinEkrani extends ConsumerStatefulWidget {
  const OzelBesinEkrani({super.key, this.editId, this.initialName});
  final String? editId;
  final String? initialName;

  @override
  ConsumerState<OzelBesinEkrani> createState() => _OzelBesinEkraniState();
}

class _OzelBesinEkraniState extends ConsumerState<OzelBesinEkrani> {
  final _ad = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _karb = TextEditingController();
  final _yag = TextEditingController();
  final _adetG = TextEditingController();
  final _porsG = TextEditingController();

  Food? _editing;
  final Map<String, String> _hata = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final id = widget.editId;
    if (id != null) {
      _editing = ref.read(foodByIdProvider(id));
      final f = _editing;
      if (f != null) {
        _ad.text = f.name;
        _kcal.text = fieldNum(f.kcal);
        _protein.text = fieldNum(f.protein);
        _karb.text = fieldNum(f.carbs);
        _yag.text = fieldNum(f.fat);
        for (final s in f.servings) {
          if (s.unit == FoodUnit.piece && _adetG.text.isEmpty) {
            _adetG.text = fieldNum(s.grams);
          } else if (s.unit == FoodUnit.portion && _porsG.text.isEmpty) {
            _porsG.text = fieldNum(s.grams);
          }
        }
      }
    } else if (widget.initialName != null) {
      _ad.text = widget.initialName!;
    }
  }

  @override
  void dispose() {
    for (final c in [_ad, _kcal, _protein, _karb, _yag, _adetG, _porsG]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _dolu => [_ad, _kcal, _protein, _karb, _yag, _adetG, _porsG]
      .any((c) => c.text.trim().isNotEmpty);

  /// Makro enerjisi (4/4/9) girilen kcal'dan %25'ten fazla sapıyor mu? Bloklamaz.
  bool get _tutarsiz => _hesaplananKcal != null;

  /// Tutarsızsa makrolardan hesaplanan kcal (yuvarlanmış); değilse null.
  int? get _hesaplananKcal {
    final k = parseNum(_kcal.text);
    final p = parseNum(_protein.text);
    final c = parseNum(_karb.text);
    final y = parseNum(_yag.text);
    if (k == null || p == null || c == null || y == null || k <= 0) {
      return null;
    }
    final hesap = p * 4 + c * 4 + y * 9;
    return (hesap - k).abs() / k > 0.25 ? hesap.round() : null;
  }

  String? _sayi(TextEditingController c, String key,
      {bool zorunlu = true}) {
    final t = c.text.trim();
    if (t.isEmpty) return zorunlu ? S.fieldRequired : null;
    final v = parseNum(t);
    if (v == null) return S.fieldNumber;
    if (v < 0) return S.negativeNotAllowed;
    return null;
  }

  Future<bool> _vazgec() async {
    if (!_dolu) return true;
    final cik = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.discardTitle),
        content: const Text(S.discardBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(S.keepEditing)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(S.discard)),
        ],
      ),
    );
    return cik == true;
  }

  Future<void> _kaydet({bool kontrolEt = true}) async {
    if (_busy) return;
    final hata = <String, String>{};
    final ad = _ad.text.trim();
    if (ad.length < 2 || ad.length > Food.maxNameLength) hata['name'] = S.nameLength;
    final k = _sayi(_kcal, 'kcal');
    final p = _sayi(_protein, 'protein');
    final c = _sayi(_karb, 'carbs');
    final y = _sayi(_yag, 'fat');
    final a = _sayi(_adetG, 'adet', zorunlu: false);
    final o = _sayi(_porsG, 'portion', zorunlu: false);
    if (k != null) hata['kcal'] = k;
    if (p != null) hata['protein'] = p;
    if (c != null) hata['carbs'] = c;
    if (y != null) hata['fat'] = y;
    if (a != null) hata['adet'] = a;
    if (o != null) hata['portion'] = o;
    if (hata.isNotEmpty) {
      setState(() {
        _hata
          ..clear()
          ..addAll(hata);
      });
      return;
    }

    // Çift ad uyarısı (kendisi hariç).
    if (kontrolEt) {
      final katlanmis = foldTr(ad);
      final var_ = ref
          .read(allFoodsProvider)
          .any((f) => f.id != _editing?.id && foldTr(f.name) == katlanmis);
      if (var_) {
        final devam = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text(S.duplicateTitle),
            content: const Text(S.duplicateBody),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(S.cancel)),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(S.saveAnyway)),
            ],
          ),
        );
        if (devam != true || !mounted) return;
      }
    }

    final adetG = parseNum(_adetG.text);
    final porsG = parseNum(_porsG.text);
    final food = Food.custom(
      id: _editing?.id ?? '',
      name: ad,
      kcal: parseNum(_kcal.text)!,
      protein: parseNum(_protein.text)!,
      carbs: parseNum(_karb.text)!,
      fat: parseNum(_yag.text)!,
      servings: [
        if (adetG != null && adetG > 0)
          Serving(unit: FoodUnit.piece, name: '1 adet', grams: adetG),
        if (porsG != null && porsG > 0)
          Serving(unit: FoodUnit.portion, name: '1 porsiyon', grams: porsG),
      ],
    );
    setState(() => _busy = true);
    try {
      final saved = await ref.read(foodActionsProvider).saveCustom(food);
      if (mounted) context.pop(saved);
    } on ValidationException catch (e) {
      if (!mounted) return;
      final m = <String, String>{};
      for (final en in e.errors.entries) {
        m[switch (en.key) {
          'macros' => 'fat',
          'servings' => 'adet',
          _ => en.key,
        }] = en.value;
      }
      setState(() {
        _busy = false;
        _hata
          ..clear()
          ..addAll(m);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: const Text(S.customSaveError),
          action: SnackBarAction(label: S.retry, onPressed: _kaydet),
        ));
    }
  }

  Widget _alan(TextEditingController c, String etiket, String key,
      {String? sonek, String? ipucu, bool metin = false}) {
    return TextField(
      controller: c,
      keyboardType: metin
          ? TextInputType.text
          : const TextInputType.numberWithOptions(decimal: true),
      textCapitalization:
          metin ? TextCapitalization.sentences : TextCapitalization.none,
      inputFormatters: metin
          ? [LengthLimitingTextInputFormatter(Food.maxNameLength)]
          : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))],
      onChanged: (_) => setState(() => _hata.remove(key)),
      decoration: InputDecoration(
        labelText: etiket,
        hintText: ipucu,
        suffixText: sonek,
        errorText: _hata[key],
        errorMaxLines: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_dolu,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _vazgec() && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: baslikBosluk(context, geri: true),
          leading: IconButton(
            tooltip: S.back,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              if (await _vazgec() && context.mounted) context.pop();
            },
          ),
          title: Semantics(header: true, child: const Text(S.customTitle)),
        ),
        body: ContentWidth(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  children: [
                    _alan(_ad, S.customName, 'name',
                        ipucu: S.customNameHint, metin: true),
                    const SizedBox(height: 16),
                    Text(S.baseAmount, style: tt.titleSmall),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(label: Text(S.base100g)),
                    ),
                    const SizedBox(height: 4),
                    Text(S.baseHint,
                        style: tt.bodyMedium
                            ?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 16),
                    _alan(_kcal, S.energyKcal, 'kcal'),
                    const SizedBox(height: 16),
                    _alan(_protein, S.proteinG, 'protein'),
                    const SizedBox(height: 16),
                    _alan(_karb, S.carbsG, 'carbs'),
                    const SizedBox(height: 16),
                    _alan(_yag, S.fatG, 'fat'),
                    if (_tutarsiz) ...[
                      const SizedBox(height: 12),
                      InfoBand(
                          text: S.inconsistentMacrosDetail(
                              fmtInt(_hesaplananKcal!),
                              fmtInt(parseNum(_kcal.text)!))),
                    ],
                    const SizedBox(height: 24),
                    Text(S.servingDefs, style: tt.titleSmall),
                    const SizedBox(height: 8),
                    _alan(_adetG, S.pieceGrams, 'adet', sonek: 'g'),
                    const SizedBox(height: 16),
                    _alan(_porsG, S.portionGrams, 'portion', sonek: 'g'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 56)),
                        onPressed: _busy ? null : _kaydet,
                        child: const Text(S.save),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                          minimumSize: const Size(0, 48)),
                      onPressed: () async {
                        if (await _vazgec() && context.mounted) context.pop();
                      },
                      child: const Text(S.cancel),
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
