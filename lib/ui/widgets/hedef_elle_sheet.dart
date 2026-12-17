import 'package:flutter/material.dart';

import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import '../theme/app_colors.dart';

/// Elle hedef sheet'inin sonucu. [goal] null ise "Otomatiğe dön" seçilmiştir.
/// (Sheet kapatılırsa [showManualGoalSheet] null döner: değişiklik yok.)
class ManualGoalChoice {
  const ManualGoalChoice(this.goal);
  final ManualGoal? goal;
}

/// "Hedefi elle ayarla": günlük kalori ±50 kcal (alt sınırın altına inmez) ve
/// makro yüzdeleri ±5 (toplam her zaman %100). Onay ekranından ve Ayarlar'dan açılır.
Future<ManualGoalChoice?> showManualGoalSheet(
  BuildContext context, {
  required Sex sex,
  required int autoKcal,
  required ManualGoal initial,
  required bool isManual,
}) {
  // Açık kalan snackbar (ör. "Hedef kaydedildi.") sheet düğmelerini örtmesin.
  ScaffoldMessenger.of(context).clearSnackBars();
  return showModalBottomSheet<ManualGoalChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder:
        (ctx) => _HedefElleSheet(
          sex: sex,
          autoKcal: autoKcal,
          initial: initial,
          isManual: isManual,
        ),
  );
}

class _HedefElleSheet extends StatefulWidget {
  const _HedefElleSheet({
    required this.sex,
    required this.autoKcal,
    required this.initial,
    required this.isManual,
  });

  final Sex sex;
  final int autoKcal;
  final ManualGoal initial;
  final bool isManual;

  @override
  State<_HedefElleSheet> createState() => _HedefElleSheetState();
}

class _HedefElleSheetState extends State<_HedefElleSheet> {
  late int _kcal = widget.initial.kcal;
  late MacroSplit _split = widget.initial.split;

  int get _floor => CalorieCalculator.floorFor(widget.sex);

  void _kcalDegis(int delta) => setState(() {
    _kcal = (_kcal + delta).clamp(_floor, ManualGoal.maxKcal);
  });

  void _makroDegis(Macro m, int delta) => setState(() {
    final now = switch (m) {
      Macro.protein => _split.proteinPct,
      Macro.carbs => _split.carbsPct,
      Macro.fat => _split.fatPct,
    };
    _split = _split.withPct(m, now + delta);
  });

  Widget _makro(Macro m, String ad, Color renk, int pct, double gram) {
    return _Stepper(
      etiket: ad,
      renk: renk,
      deger: '%$pct · ${fmtInt(gram)} g',
      anlat: '${S.macroPct(ad, pct)}, ${fmtInt(gram)} gram',
      azaltEtiket: S.macroLess(ad),
      artirEtiket: S.macroMore(ad),
      azalt:
          pct <= MacroSplit.minPct
              ? null
              : () => _makroDegis(m, -MacroSplit.stepPct),
      artir:
          pct >= MacroSplit.maxPct
              ? null
              : () => _makroDegis(m, MacroSplit.stepPct),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final br = context.besin;
    final gram = CalorieCalculator.macroTargets(_kcal, _split);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(S.manualGoal, style: tt.titleLarge),
          ),
          const SizedBox(height: 4),
          Text(
            S.manualGoalHint,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _Stepper(
            etiket: S.dailyCalories,
            deger: '${fmtInt(_kcal)} ${S.kcal}',
            anlat: '${fmtInt(_kcal)} kilokalori',
            azaltEtiket: S.kcalLess,
            artirEtiket: S.kcalMore,
            azalt:
                _kcal <= _floor
                    ? null
                    : () => _kcalDegis(-ManualGoal.stepKcal),
            artir:
                _kcal >= ManualGoal.maxKcal
                    ? null
                    : () => _kcalDegis(ManualGoal.stepKcal),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${S.manualGoalFloor(fmtInt(_floor))} · ${S.autoGoalIs(fmtInt(widget.autoKcal))}',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          const Divider(height: 32),
          _makro(
            Macro.protein,
            S.protein,
            br.protein,
            _split.proteinPct,
            gram.proteinG,
          ),
          const SizedBox(height: 8),
          _makro(Macro.carbs, S.carbs, br.karb, _split.carbsPct, gram.carbsG),
          const SizedBox(height: 8),
          _makro(Macro.fat, S.fat, br.yag, _split.fatPct, gram.fatG),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            label:
                'Toplam yüzde ${_split.proteinPct + _split.carbsPct + _split.fatPct}',
            child: ExcludeSemantics(
              child: Text(
                S.macroTotal,
                style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed:
                  () => Navigator.pop(
                    context,
                    ManualGoalChoice(ManualGoal(kcal: _kcal, split: _split)),
                  ),
              child: const Text(S.save),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.isManual)
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed:
                        () => Navigator.pop(
                          context,
                          const ManualGoalChoice(null),
                        ),
                    child: const Text(S.backToAuto),
                  ),
                ),
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(S.cancel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Etiket + değer ve yanında − / + düğmeleri (her biri 48 dp, kendi semantics'iyle).
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.etiket,
    required this.deger,
    required this.anlat,
    required this.azaltEtiket,
    required this.artirEtiket,
    required this.azalt,
    required this.artir,
    this.renk,
  });

  final String etiket;
  final String deger;
  final String anlat;
  final String azaltEtiket;
  final String artirEtiket;
  final VoidCallback? azalt;
  final VoidCallback? artir;
  final Color? renk;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        if (renk != null) ...[
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: renk, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Semantics(
            liveRegion: true,
            label: '$etiket: $anlat',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(etiket, style: tt.titleSmall),
                  Text(deger, style: tt.titleMedium),
                ],
              ),
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: azaltEtiket,
          onPressed: azalt,
          icon: const Icon(Icons.remove_rounded),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: artirEtiket,
          onPressed: artir,
          icon: const Icon(Icons.add_rounded),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
      ],
    );
  }
}
