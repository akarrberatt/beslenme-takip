import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/settings_repository.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../providers/ui_providers.dart';
import '../providers/water_ui.dart';
import '../strings.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/kalori_halkasi.dart';
import '../widgets/makro_cubugu.dart';
import '../widgets/ogun_karti.dart';
import '../widgets/porsiyon_secici.dart';
import '../widgets/su_sayaci.dart';

/// "Besin ekle" ekranına giden adres.
String eklePath(MealType meal, DateTime day) =>
    '/ekle?ogun=${meal.name}&gun=${dayKey(day)}';

/// Bugün ve Gün detayı ekranlarının ortak gövdesi: halka, makrolar, öğünler, su.
class GunGorunumu extends ConsumerStatefulWidget {
  const GunGorunumu({super.key, required this.day, this.bugun = false});

  final DateTime day;
  final bool bugun;

  @override
  ConsumerState<GunGorunumu> createState() => _GunGorunumuState();
}

class _GunGorunumuState extends ConsumerState<GunGorunumu> {
  /// Kaydırarak silinen kayıtlar, depo yazımı bitene dek listeden hemen çıkarılır.
  final Set<String> _gizli = {};

  DateTime get _day => dateOnly(widget.day);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.bugun) {
        ref.read(ringIntroPlayedProvider.notifier).markPlayed();
      }
    });
  }

  Future<void> _kayitTikla(MealEntry e) async {
    final food = ref.read(foodByIdProvider(e.foodId));
    if (food == null) return;
    final result = await showPortionSheet(
      context,
      food: food,
      meal: e.mealType,
      day: _day,
      edit: e,
    );
    if (!mounted || result == null) return;
    if (result.action == PortionAction.deleted) {
      silmeBildir(context, ref, result.entry);
    }
  }

  Future<void> _kaydirSil(MealEntry e) async {
    setState(() => _gizli.add(e.id));
    await ref.read(diaryActionsProvider).delete(e);
    if (!mounted) return;
    setState(() => _gizli.remove(e.id));
    silmeBildir(context, ref, e);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final br = context.besin;
    final day = _day;
    final summary = ref.watch(daySummaryProvider(day));
    final entries = ref.watch(entriesForDayProvider(day));
    final plan = summary.plan;
    final introPlayed = ref.watch(ringIntroPlayedProvider);
    final waterMl = ref.watch(waterTotalProvider(day));
    final waterGoal = ref.watch(waterGoalProvider);
    final kalan = summary.remainingKcal;
    final asim = kalan != null && kalan < 0 ? -kalan : 0.0;

    final gorunen = [
      for (final e in entries)
        if (!_gizli.contains(e.id)) e,
    ];

    final yuzde =
        plan == null || plan.targetKcal <= 0
            ? null
            : (summary.consumed.kcal / plan.targetKcal * 100).round();

    // B3: "Besin ekle" yüzer düğme değil, listenin altında sabit şerittir; böylece
    // hiçbir öğün "+" düğmesinin üstünü örtmez.
    final liste = ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 24,
              runSpacing: 16,
              children: [
                KaloriHalkasi(
                  alinan: summary.consumed.kcal,
                  hedef: plan?.targetKcal.toDouble() ?? 0,
                  ilkAcilis: widget.bugun && !introPlayed,
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Deger(
                      etiket: S.consumed,
                      deger: fmtInt(summary.consumed.kcal),
                    ),
                    const SizedBox(height: 8),
                    _Deger(
                      etiket: S.target,
                      deger: plan == null ? '—' : fmtInt(plan.targetKcal),
                      not: plan != null && plan.isManual ? S.manualBadge : null,
                    ),
                    if (yuzde != null) ...[
                      const SizedBox(height: 8),
                      _Deger(
                        etiket: S.goalOf,
                        deger: '%$yuzde',
                        birim: '',
                        sesli: S.goalPercent(yuzde),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        if (plan != null && plan.floorApplied) ...[
          const SizedBox(height: 8),
          const InfoBand(text: S.floorNote),
        ],
        if (plan == null) ...[
          const SizedBox(height: 8),
          const InfoBand(text: '${S.noPlanTitle}. ${S.noPlanBody}'),
        ],
        if (asim > 0) ...[
          const SizedBox(height: 8),
          InfoBand(
            text:
                widget.bugun
                    ? S.overBanner(fmtInt(asim))
                    : S.overBannerPast(fmtInt(asim)),
            background: cs.tertiaryContainer,
            foreground: cs.onTertiaryContainer,
          ),
        ],
        if (plan != null) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  MakroCubugu(
                    ad: S.protein,
                    alinan: summary.consumed.protein,
                    hedef: plan.macros.proteinG,
                    renk: br.protein,
                  ),
                  const SizedBox(height: 8),
                  MakroCubugu(
                    ad: S.carbs,
                    alinan: summary.consumed.carbs,
                    hedef: plan.macros.carbsG,
                    renk: br.karb,
                  ),
                  const SizedBox(height: 8),
                  MakroCubugu(
                    ad: S.fat,
                    alinan: summary.consumed.fat,
                    hedef: plan.macros.fatG,
                    renk: br.yag,
                  ),
                ],
              ),
            ),
          ),
        ],
        if (entries.isEmpty && widget.bugun) ...[
          const SizedBox(height: 12),
          Text(
            S.firstFoodHint,
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 8),
        for (final m in MealType.values) ...[
          OgunKarti(
            key: ValueKey('ogun-${m.name}'),
            ogun: m,
            kayitlar: [
              for (final e in gorunen)
                if (e.mealType == m) e,
            ],
            toplamKcal: summary.byMeal[m]?.kcal ?? 0,
            onEkle: () => context.push(eklePath(m, day)),
            onKayitTikla: _kayitTikla,
            onKayitSil: _kaydirSil,
          ),
          const SizedBox(height: 8),
        ],
        SuSayaci(
          ml: waterMl,
          hedefMl: waterGoal,
          onDegis: (v) => setWaterTotal(ref, day, v),
        ),
      ],
    );
    return Column(
      children: [Expanded(child: liste), BesinEkleSeridi(day: day)],
    );
  }
}

class _Deger extends StatelessWidget {
  const _Deger({
    required this.etiket,
    required this.deger,
    this.birim = ' ${S.kcal}',
    this.sesli,
    this.not,
  });
  final String etiket;
  final String deger;
  final String birim;
  final String? sesli;
  final String? not;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: sesli ?? '$etiket $deger kilokalori',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              etiket,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            Text('$deger$birim', style: tt.titleLarge),
            if (not != null)
              Text(
                not!,
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

/// Silinen kayıt için "Geri al" çubuğu (4 sn).
void silmeBildir(BuildContext context, WidgetRef ref, MealEntry e) {
  final food = ref.read(foodByIdProvider(e.foodId));
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(S.deletedSnack(food?.name ?? S.deletedFood)),
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: S.undo,
        onPressed:
            () => ref
                .read(diaryActionsProvider)
                .add(
                  date: e.date,
                  mealType: e.mealType,
                  foodId: e.foodId,
                  amount: e.amount,
                  unit: e.unit,
                  servingName: e.servingName,
                ),
      ),
    ),
  );
}

/// Bugün ve Gün detayı ekranlarının ortak "Besin ekle" şeridi (listenin altında sabit).
class BesinEkleSeridi extends StatelessWidget {
  const BesinEkleSeridi({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed:
                () => context.push(
                  eklePath(mealForHour(DateTime.now().hour), day),
                ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(S.addFood),
          ),
        ),
      ),
    );
  }
}
