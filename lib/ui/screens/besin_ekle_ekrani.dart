import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../providers/ui_providers.dart';
import '../strings.dart';
import '../widgets/besin_satiri.dart';
import '../widgets/common.dart';
import '../widgets/durumlar.dart';
import '../widgets/ogun_karti.dart';
import '../widgets/porsiyon_secici.dart';

enum _Cip { son, sik, ozel }

class BesinEkleEkrani extends ConsumerStatefulWidget {
  const BesinEkleEkrani({super.key, required this.meal, required this.day});
  final MealType meal;
  final DateTime day;

  @override
  ConsumerState<BesinEkleEkrani> createState() => _BesinEkleEkraniState();
}

class _BesinEkleEkraniState extends ConsumerState<BesinEkleEkrani> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  late MealType _meal;
  String _query = '';
  _Cip _cip = _Cip.son;

  @override
  void initState() {
    super.initState();
    _meal = widget.meal;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    setState(() {}); // temizle düğmesi
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _query = v.trim());
    });
  }

  void _temizle() {
    _debounce?.cancel();
    _ctrl.clear();
    setState(() => _query = '');
  }

  Future<void> _sheetAc(Food food, {MealEntry? onceki}) async {
    final result = await showPortionSheet(
      context,
      food: food,
      meal: _meal,
      day: widget.day,
      initialAmount: onceki?.amount,
      initialUnit: onceki?.unit,
      initialServing: onceki?.servingName,
    );
    if (!mounted || result == null) return;
    if (result.action == PortionAction.added) {
      // Sheet'teki "Ekle"den sonra geldiğimiz ekrana (Bugün / Gün detayı) dön;
      // "Geri al" çubuğu uygulama genelindeki ScaffoldMessenger'da kalır.
      _eklendiBildir(food, result.entry);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/bugun');
      }
    }
  }

  void _eklendiBildir(Food food, MealEntry entry) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(S.addedToMeal(food.name, entry.mealType.shortLabel)),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: S.undo,
          onPressed: () => ref.read(diaryActionsProvider).delete(entry),
        ),
      ),
    );
  }

  /// "+" düğmesi: HER besinde (tarif kaynaklı "yaklaşık" olanlar dahil) hemen ekler,
  /// sheet açmaz. Miktar: son kullanılan porsiyon; geçmiş yoksa besinin ilk porsiyonu
  /// (1 porsiyon / 1 adet), o da yoksa 100 g. Snackbar'daki "Geri al" ile geri alınır.
  Future<void> _hizliEkle(Food food) async {
    final onceki = ref.read(foodUsageProvider).last[food.id];
    final double amount;
    final FoodUnit unit;
    final String? servingName;
    if (onceki != null) {
      amount = onceki.amount;
      unit = onceki.unit;
      servingName = onceki.servingName;
    } else {
      final s =
          food.servingFor(FoodUnit.portion) ?? food.servingFor(FoodUnit.piece);
      amount = s == null ? 100 : 1;
      unit = s?.unit ?? FoodUnit.gram;
      servingName = s?.name;
    }
    final entry = await ref
        .read(diaryActionsProvider)
        .add(
          date: widget.day,
          mealType: _meal,
          foodId: food.id,
          amount: amount,
          unit: unit,
          servingName: servingName,
        );
    if (mounted) _eklendiBildir(food, entry);
  }

  Future<void> _ozelOlustur({String? ad}) async {
    final saved = await context.push<Food>(
      '/ozel-besin${ad == null ? '' : '?ad=${Uri.encodeQueryComponent(ad)}'}',
    );
    if (!mounted || saved == null) return;
    _temizle();
    setState(() => _cip = _Cip.ozel);
    await _sheetAc(saved);
  }

  Future<void> _ozelMenu(Food food) async {
    final secim = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    food.name,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                ListTile(
                  minTileHeight: 56,
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text(S.editCustom),
                  onTap: () => Navigator.pop(ctx, 'duzenle'),
                ),
                ListTile(
                  minTileHeight: 56,
                  leading: Icon(
                    Icons.delete_rounded,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                  title: Text(
                    S.delete,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                  onTap: () => Navigator.pop(ctx, 'sil'),
                ),
              ],
            ),
          ),
    );
    if (!mounted || secim == null) return;
    if (secim == 'duzenle') {
      await context.push<Food>(
        '/ozel-besin?id=${Uri.encodeQueryComponent(food.id)}',
      );
    } else {
      await _ozelSil(food);
    }
  }

  Future<void> _ozelSil(Food food) async {
    final kullanim = ref.read(customFoodUsageCountProvider(food.id));
    final onay = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              kullanim > 0 ? S.customInUseTitle : S.deleteCustomTitle,
            ),
            content: Text(
              kullanim > 0 ? S.customInUseBody(kullanim) : S.deleteCustomBody,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(S.cancel),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(kullanim > 0 ? S.deleteAnyway : S.delete),
              ),
            ],
          ),
    );
    if (onay != true || !mounted) return;
    await ref.read(foodActionsProvider).deleteCustom(food.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(S.customDeleted(food.name))));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final usage = ref.watch(foodUsageProvider);
    final arama = _query.isNotEmpty;

    List<Food> liste;
    if (arama) {
      liste = ref.watch(foodSearchProvider(_query));
    } else {
      List<Food> ids(List<String> l) => [
        for (final id in l)
          if (ref.watch(foodByIdProvider(id)) case final f?) f,
      ];
      liste = switch (_cip) {
        _Cip.son => ids(usage.recent),
        _Cip.sik => ids(usage.frequent),
        _Cip.ozel => ref.watch(customFoodsProvider).reversed.toList(),
      };
    }

    Widget govde;
    if (liste.isEmpty) {
      govde =
          arama
              ? BosDurum(
                ikon: Icons.search_off_rounded,
                baslik: S.noResultTitle(_query),
                aciklama: S.noResultBody,
                eylemMetni: S.createCustomFromSearch,
                onEylem: () => _ozelOlustur(ad: _query),
              )
              : _cip == _Cip.ozel
              ? BosDurum(
                ikon: Icons.edit_note_rounded,
                baslik: S.noCustomTitle,
                aciklama: S.noCustomBody,
                eylemMetni: S.createCustom,
                onEylem: _ozelOlustur,
              )
              : BosDurum(
                ikon: Icons.restaurant_menu_rounded,
                baslik: S.noHistoryTitle,
                aciklama: S.noHistoryBody,
                eylemMetni: S.createCustom,
                onEylem: _ozelOlustur,
              );
      govde = Center(child: SingleChildScrollView(child: govde));
    } else {
      govde = ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: liste.length + 1,
        itemBuilder: (context, i) {
          if (i == liste.length) return _OzelBaglanti(onTap: _ozelOlustur);
          final f = liste[i];
          return BesinSatiri(
            key: ValueKey('besin-${f.id}'),
            ad: f.name,
            altMetin: S.per100(fmtInt(f.kcal)),
            vurgu: arama ? _query : '',
            ozel: f.isCustom,
            yaklasik: isApproxFood(f),
            minHeight: 72,
            onTap: () => _sheetAc(f),
            onLongPress: f.isCustom ? () => _ozelMenu(f) : null,
            sonOge: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // B5: özel besinde görünür "⋮" menüsü (uzun basış da çalışır).
                if (f.isCustom)
                  IconButton(
                    tooltip: S.foodOptions(f.name),
                    icon: const Icon(Icons.more_vert_rounded),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => _ozelMenu(f),
                  ),
                IconButton.filledTonal(
                  tooltip: S.quickAddFood(f.name),
                  icon: const Icon(Icons.add_rounded),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => _hizliEkle(f),
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: baslikBosluk(context, geri: true),
        title: PopupMenuButton<MealType>(
          tooltip: S.chooseMeal,
          initialValue: _meal,
          onSelected: (m) => setState(() => _meal = m),
          itemBuilder:
              (_) => [
                for (final m in MealType.values)
                  PopupMenuItem(value: m, child: Text(m.label)),
              ],
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      S.addToMeal(_meal.shortLabel),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_drop_down_rounded),
              ],
            ),
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _ctrl,
                  onChanged: _onChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: S.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon:
                        _ctrl.text.isEmpty
                            ? null
                            : IconButton(
                              tooltip: S.clearSearch,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: _temizle,
                            ),
                  ),
                ),
              ),
              if (!arama)
                // 360 dp'de üç çip yatay taşmaz: sığmayan alt satıra sarılır.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 0,
                      children: [
                        for (final (c, ad) in [
                          (_Cip.son, S.chipRecent),
                          (_Cip.sik, S.chipFrequent),
                          (_Cip.ozel, S.chipCustom),
                        ])
                          ChoiceChip(
                            label: Text(ad),
                            selected: _cip == c,
                            onSelected: (_) => setState(() => _cip = c),
                          ),
                      ],
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${liste.length} sonuç',
                      style: tt.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              Expanded(child: govde),
            ],
          ),
        ),
      ),
    );
  }
}

class _OzelBaglanti extends StatelessWidget {
  const _OzelBaglanti({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Icon(Icons.edit_note_rounded, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              S.notFoundCta,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onTap,
            child: const Text(S.createCustom),
          ),
        ],
      ),
    );
  }
}
