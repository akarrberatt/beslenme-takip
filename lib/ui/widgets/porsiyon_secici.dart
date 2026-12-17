import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import '../theme/app_colors.dart';
import 'common.dart';
import 'ogun_karti.dart';

/// Sheet kapanınca dönen sonuç.
enum PortionAction { added, updated, deleted }

class PortionResult {
  const PortionResult(this.action, this.entry, {this.before});
  final PortionAction action;

  /// Eklenen/güncellenen/silinen kayıt (silmede silinen kayıt).
  final MealEntry entry;

  /// Güncellemede eski hali (geri alma için).
  final MealEntry? before;
}

/// Porsiyon seçici alt sheet'i (akis.md §3a).
/// [edit] verilirse düzenleme kipidir ("Kaydet" + "Sil").
Future<PortionResult?> showPortionSheet(
  BuildContext context, {
  required Food food,
  required MealType meal,
  required DateTime day,
  MealEntry? edit,
  double? initialAmount,
  FoodUnit? initialUnit,
  String? initialServing,
}) {
  return showModalBottomSheet<PortionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (_) => PorsiyonSecici(
          food: food,
          meal: meal,
          day: day,
          edit: edit,
          initialAmount: initialAmount,
          initialUnit: initialUnit,
          initialServing: initialServing,
        ),
  );
}

class PorsiyonSecici extends ConsumerStatefulWidget {
  const PorsiyonSecici({
    super.key,
    required this.food,
    required this.meal,
    required this.day,
    this.edit,
    this.initialAmount,
    this.initialUnit,
    this.initialServing,
  });

  final Food food;
  final MealType meal;
  final DateTime day;
  final MealEntry? edit;
  final double? initialAmount;
  final FoodUnit? initialUnit;
  final String? initialServing;

  @override
  ConsumerState<PorsiyonSecici> createState() => _PorsiyonSeciciState();
}

class _PorsiyonSeciciState extends ConsumerState<PorsiyonSecici> {
  late FoodUnit _unit;
  late MealType _meal;
  String? _servingName;
  late final TextEditingController _ctrl;
  bool _busy = false;
  String? _serverError;

  static const _minAmount = 0.1;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _meal = e?.mealType ?? widget.meal;
    var unit = e?.unit ?? widget.initialUnit ?? FoodUnit.gram;
    if (!widget.food.units.contains(unit)) unit = FoodUnit.gram;
    _unit = unit;
    _servingName = e?.servingName ?? widget.initialServing;
    if (_unit != FoodUnit.gram &&
        widget.food.servingFor(_unit, name: _servingName) == null) {
      _unit = FoodUnit.gram;
      _servingName = null;
    }
    final amount =
        e?.amount ??
        widget.initialAmount ??
        (_unit == FoodUnit.gram ? 100.0 : 1.0);
    _ctrl = TextEditingController(text: fieldNum(amount));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double? get _amount => parseNum(_ctrl.text);

  double get _step => _unit == FoodUnit.gram ? 10 : 0.5;

  double get _maxAmount => _unit == FoodUnit.gram ? 5000 : 99;

  String? get _amountError {
    final a = _amount;
    if (_ctrl.text.trim().startsWith('-')) return S.negativeNotAllowed;
    if (a == null || a < _minAmount - 1e-9) return S.amountInvalid;
    if (a > _maxAmount + 1e-9) {
      return S.amountTooBig(
        '${fmtAmount(_maxAmount)} ${_unit == FoodUnit.gram ? 'g' : _unit.label}',
      );
    }
    return null;
  }

  Serving? get _serving =>
      _unit == FoodUnit.gram
          ? null
          : widget.food.servingFor(_unit, name: _servingName);

  Nutrition? get _nutrition {
    final a = _amount;
    if (_amountError != null || a == null) return null;
    return widget.food.nutritionFor(a, _unit, servingName: _serving?.name);
  }

  void _setAmount(double v) {
    final clamped = v.clamp(_minAmount, _maxAmount).toDouble();
    setState(
      () => _ctrl.text = fieldNum(double.parse(clamped.toStringAsFixed(2))),
    );
  }

  void _setUnit(FoodUnit u) {
    if (u == _unit) return;
    setState(() {
      _unit = u;
      _servingName =
          u == FoodUnit.gram ? null : widget.food.servingFor(u)?.name;
      _ctrl.text = fieldNum(u == FoodUnit.gram ? 100 : 1);
    });
  }

  Future<void> _submit() async {
    final a = _amount;
    if (_amountError != null || a == null || _busy) return;
    setState(() {
      _busy = true;
      _serverError = null;
    });
    final actions = ref.read(diaryActionsProvider);
    final servingName = _serving?.name;
    try {
      PortionResult result;
      if (widget.edit != null) {
        final before = widget.edit!;
        final updated = MealEntry(
          id: before.id,
          date: before.date,
          mealType: _meal,
          foodId: before.foodId,
          amount: a,
          unit: _unit,
          servingName: servingName,
        );
        await actions.update(updated);
        result = PortionResult(PortionAction.updated, updated, before: before);
      } else {
        final added = await actions.add(
          date: widget.day,
          mealType: _meal,
          foodId: widget.food.id,
          amount: a,
          unit: _unit,
          servingName: servingName,
        );
        result = PortionResult(PortionAction.added, added);
      }
      if (mounted) Navigator.of(context).pop(result);
    } on ValidationException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _serverError = e.errors.values.first;
        });
      }
    }
  }

  Future<void> _delete() async {
    final e = widget.edit;
    if (e == null || _busy) return;
    setState(() => _busy = true);
    await ref.read(diaryActionsProvider).delete(e);
    if (mounted) {
      Navigator.of(context).pop(PortionResult(PortionAction.deleted, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final br = context.besin;
    final food = widget.food;
    final nut = _nutrition;
    final error = _amountError ?? _serverError;
    final editing = widget.edit != null;
    final serving = _serving;
    final servings = [
      for (final s in food.servings)
        if (s.unit == _unit) s,
    ];
    final approx = isApproxFood(food) || _unit != FoodUnit.gram;

    // Hedef aşımı uyarısı: günün hedefi + bu kayıt eklenince.
    final summary = ref.watch(daySummaryProvider(dateOnly(widget.day)));
    String? overBanner;
    if (nut != null && summary.plan != null) {
      final already =
          widget.edit == null
              ? 0.0
              : ref.watch(entryNutritionProvider(widget.edit!)).kcal;
      final over =
          summary.consumed.kcal - already + nut.kcal - summary.plan!.targetKcal;
      if (over > 0.5) overBanner = S.willExceed(fmtInt(over));
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(food.name, style: tt.headlineSmall),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  S.per100gKcal(fmtInt(food.kcal)),
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                if (food.isCustom) const TextBadge(S.customBadge),
                if (isApproxFood(food)) const ApproxTag(),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedButton<FoodUnit>(
              showSelectedIcon: false,
              segments: [
                for (final u in FoodUnit.values)
                  ButtonSegment<FoodUnit>(
                    value: u,
                    enabled: food.units.contains(u),
                    label: Text(switch (u) {
                      FoodUnit.gram => S.unitGram,
                      FoodUnit.piece => S.unitPiece,
                      FoodUnit.portion => S.unitPortion,
                    }),
                    tooltip: food.units.contains(u) ? null : S.unitMissing,
                  ),
              ],
              selected: {_unit},
              onSelectionChanged: (s) => _setUnit(s.first),
            ),
            if (servings.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in servings)
                    ChoiceChip(
                      label: Text(s.name),
                      selected: s.name == (serving?.name),
                      onSelected: (_) => setState(() => _servingName = s.name),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: S.decrease,
                  onPressed: () => _setAmount((_amount ?? _minAmount) - _step),
                  icon: const Icon(Icons.remove_rounded),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _ctrl,
                    textAlign: TextAlign.center,
                    style: tt.headlineSmall,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      // '-' bilerek geçer: sessizce yutulmaz, satır içi hata gösterilir.
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]')),
                    ],
                    decoration: InputDecoration(
                      labelText: S.amount,
                      isDense: false,
                      error: null,
                    ),
                    onChanged: (_) => setState(() => _serverError = null),
                  ),
                ),
                const SizedBox(width: 16),
                IconButton.outlined(
                  tooltip: S.increase,
                  onPressed: () => _setAmount((_amount ?? 0) + _step),
                  icon: const Icon(Icons.add_rounded),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (error != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline_rounded, size: 16, color: cs.error),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      error,
                      style: tt.bodyMedium?.copyWith(color: cs.error),
                    ),
                  ),
                ],
              )
            else
              AnimatedSwitcher(
                duration: sure(context, const Duration(milliseconds: 150)),
                child: Wrap(
                  key: ValueKey('${_unit.name}-${serving?.name}'),
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      serving == null
                          ? 'gram'
                          : S.servingLine(serving.name, fmtInt(serving.grams)),
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    if (serving != null && approx) const ApproxTag(),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      nut == null
                          ? Text('—', style: tt.displaySmall)
                          : AnimatedNumber(
                            value: nut.kcal,
                            style: tt.displaySmall!,
                            milliseconds: 200,
                          ),
                      const SizedBox(width: 6),
                      Text(
                        S.kcal,
                        style: tt.titleMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _MacroChip(
                        S.proteinShort,
                        S.protein,
                        nut?.protein,
                        br.proteinContainer,
                        br.onProteinContainer,
                      ),
                      _MacroChip(
                        S.carbsShort,
                        S.carbs,
                        nut?.carbs,
                        br.karbContainer,
                        br.onKarbContainer,
                      ),
                      _MacroChip(
                        S.fatShort,
                        S.fat,
                        nut?.fat,
                        br.yagContainer,
                        br.onYagContainer,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (overBanner != null) ...[
              const SizedBox(height: 8),
              InfoBand(
                text: overBanner,
                background: cs.tertiaryContainer,
                foreground: cs.onTertiaryContainer,
              ),
            ],
            const SizedBox(height: 16),
            // 360 dp'de dört öğün çipi tek satıra sığar (eşit genişlik, gerekirse
            // etiket küçülür); 2 satıra sarılmaz.
            Row(
              children: [
                for (final (i, m) in MealType.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Semantics(
                      label: m.label,
                      child: ExcludeSemantics(
                        child: ChoiceChip(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          labelPadding: EdgeInsets.zero,
                          showCheckmark: false,
                          label: SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(m.shortLabel),
                            ),
                          ),
                          selected: _meal == m,
                          onSelected: (_) => setState(() => _meal = m),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
              onPressed: nut == null || _busy ? null : _submit,
              child: Text(
                editing ? S.saveEdit : S.addToMealButton(_mealAcc(_meal)),
              ),
            ),
            if (editing)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: cs.error,
                  minimumSize: const Size(0, 48),
                ),
                onPressed: _busy ? null : _delete,
                child: const Text(S.delete),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Kahvaltıya ekle" için yönelme hâli (kahvaltı → kahvaltıya).
String _mealAcc(MealType m) => switch (m) {
  MealType.breakfast => 'Kahvaltıya',
  MealType.lunch => 'Öğle yemeğine',
  MealType.dinner => 'Akşam yemeğine',
  MealType.snack => 'Ara öğüne',
};

/// Başlık için de kullanılır ("Kahvaltıya ekle").
String mealDative(MealType m) => _mealAcc(m);

class _MacroChip extends StatelessWidget {
  const _MacroChip(this.kisa, this.tam, this.value, this.bg, this.fg);
  final String kisa;
  final String tam;
  final double? value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final text = value == null ? '$kisa —' : '$kisa ${fmtDec(value!)} g';
    return Semantics(
      label: value == null ? tam : '$tam ${fmtDec(value!)} gram',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(text, style: tt.labelMedium?.copyWith(color: fg)),
        ),
      ),
    );
  }
}
