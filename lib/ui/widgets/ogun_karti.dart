import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import 'besin_satiri.dart';
import 'common.dart';

extension MealTypeUi on MealType {
  IconData get icon => switch (this) {
        MealType.breakfast => Icons.free_breakfast_rounded,
        MealType.lunch => Icons.lunch_dining_rounded,
        MealType.dinner => Icons.dinner_dining_rounded,
        MealType.snack => Icons.cookie_rounded,
      };

  /// Çip ve başlıkta kısa ad (ekran okuyucu için tam ad `label`).
  String get shortLabel => S.mealShort[name]!;
}

/// Öğün kartı (bilesenler.md §3): başlık + toplam + "+" ve besin satırları.
class OgunKarti extends ConsumerStatefulWidget {
  const OgunKarti({
    super.key,
    required this.ogun,
    required this.kayitlar,
    required this.toplamKcal,
    required this.onEkle,
    required this.onKayitTikla,
    required this.onKayitSil,
  });

  final MealType ogun;
  final List<MealEntry> kayitlar;
  final double toplamKcal;
  final VoidCallback onEkle;
  final ValueChanged<MealEntry> onKayitTikla;
  final ValueChanged<MealEntry> onKayitSil;

  @override
  ConsumerState<OgunKarti> createState() => _OgunKartiState();
}

class _OgunKartiState extends ConsumerState<OgunKarti> {
  /// Kullanıcı dokunmadıysa: dolu öğün açık, boş öğün kapalı.
  bool? _kullaniciAcik;

  bool get _acik => _kullaniciAcik ?? widget.kayitlar.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final bos = widget.kayitlar.isEmpty;
    final ogun = widget.ogun;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _kullaniciAcik = !_acik),
            child: Semantics(
              button: true,
              expanded: _acik,
              label:
                  '${ogun.label}, ${fmtInt(widget.toplamKcal)} kilokalori, ${_acik ? S.collapseMeal : S.expandMeal}',
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 8),
                    child: Row(
                      children: [
                        Icon(ogun.icon, color: cs.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(ogun.label,
                              style: tt.titleMedium,
                              overflow: TextOverflow.ellipsis),
                        ),
                        AnimatedNumber(
                          value: widget.toplamKcal,
                          suffix: ' ${S.kcal}',
                          style: tt.titleSmall!.copyWith(
                              color: bos ? cs.onSurfaceVariant : null),
                        ),
                        AnimatedRotation(
                          turns: _acik ? 0.5 : 0,
                          duration:
                              sure(context, const Duration(milliseconds: 200)),
                          child: Icon(Icons.expand_more_rounded,
                              color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(width: 4),
                        IconButton.filledTonal(
                          tooltip: S.mealAddTooltip(ogun.label),
                          onPressed: widget.onEkle,
                          icon: const Icon(Icons.add_rounded),
                          constraints: const BoxConstraints(
                              minWidth: 48, minHeight: 48),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: sure(context, const Duration(milliseconds: 200)),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: !_acik
                ? const SizedBox(width: double.infinity)
                : bos
                    ? _BosSatir(onEkle: widget.onEkle)
                    : Column(
                        children: [
                          for (var i = 0; i < widget.kayitlar.length; i++) ...[
                            Divider(
                                height: 1,
                                indent: 16,
                                color: cs.outlineVariant),
                            _KayitSatiri(
                              key: ValueKey(widget.kayitlar[i].id),
                              kayit: widget.kayitlar[i],
                              onTikla: widget.onKayitTikla,
                              onSil: widget.onKayitSil,
                            ),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _BosSatir extends StatelessWidget {
  const _BosSatir({required this.onEkle});
  final VoidCallback onEkle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(S.emptyMeal,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onEkle,
            child: const Text(S.add),
          ),
        ],
      ),
    );
  }
}

class _KayitSatiri extends ConsumerWidget {
  const _KayitSatiri(
      {super.key,
      required this.kayit,
      required this.onTikla,
      required this.onSil});

  final MealEntry kayit;
  final ValueChanged<MealEntry> onTikla;
  final ValueChanged<MealEntry> onSil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final food = ref.watch(foodByIdProvider(kayit.foodId));
    final besin = ref.watch(entryNutritionProvider(kayit));
    final ad = food?.name ?? S.deletedFood;
    final miktar = food == null ? S.notFoundFood : entryAmountText(food, kayit);
    final yaklasik = isApproxFood(food) ||
        (food != null &&
            kayit.unit != FoodUnit.gram); // porsiyon gramajları tahminidir

    return Dismissible(
      key: ValueKey('dismiss-${kayit.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: cs.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_rounded, color: cs.onErrorContainer),
      ),
      onDismissed: (_) => onSil(kayit),
      child: BesinSatiri(
        ad: ad,
        altMetin: miktar,
        yaklasik: yaklasik,
        ozel: food?.isCustom ?? false,
        kcalMetni: '${fmtInt(besin.kcal)} ${S.kcal}',
        onTap: food == null ? () => onSil(kayit) : () => onTikla(kayit),
      ),
    );
  }
}
