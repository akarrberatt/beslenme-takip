import 'dart:io';

import 'package:beslenme_takip/app.dart';
import 'package:beslenme_takip/data/providers.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:beslenme_takip/ui/providers/ui_providers.dart';
import 'package:beslenme_takip/ui/reduced_motion.dart';
import 'package:beslenme_takip/ui/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// BESLENME-05: QA bulguları (B1–B8) ve "Hedefi elle ayarla" için gerçek
/// etkileşimli widget testleri (gerçek Hive, gerçek yönlendirici).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late ProviderContainer c;

  const profil = UserProfile(
    sex: Sex.female,
    birthYear: 1994,
    heightCm: 168,
    weightKg: 62,
    activity: ActivityLevel.moderate,
    goal: Goal.maintain,
  );

  Future<void> bekle(WidgetTester t, [int ms = 80]) async {
    await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  Future<void> ac(WidgetTester t, {bool profilVar = true}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    dir =
        (await t.runAsync(
          () => Directory.systemTemp.createTemp('beslenme_qa_'),
        ))!;
    final overrides =
        (await t.runAsync(() => bootstrapOverrides(storagePath: dir.path)))!;
    await t.pumpWidget(
      ProviderScope(overrides: overrides, child: const BeslenmeTakipApp()),
    );
    c = ProviderScope.containerOf(t.element(find.byType(BeslenmeTakipApp)));
    if (profilVar) {
      await t.runAsync(() => c.read(profileProvider.notifier).save(profil));
    }
    await bekle(t);
  }

  Future<void> kapat(WidgetTester t) async {
    final storage = c.read(appStorageProvider);
    await t.pumpWidget(const SizedBox());
    var kapandi = false;
    final kapaniyor = storage.close().then((_) => kapandi = true);
    for (var i = 0; i < 100 && !kapandi; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
    await kapaniyor;
    expect(kapandi, isTrue, reason: 'Hive kutuları kapanmadı');
    await t.runAsync(() => dir.delete(recursive: true));
  }

  Future<void> git(WidgetTester t, String yol) async {
    c.read(routerProvider).go(yol);
    await bekle(t);
  }

  /// Lazy listede öğeyi bul ve gerçekten ekrana getir.
  Future<void> gor(WidgetTester t, Finder f) async {
    await t.scrollUntilVisible(f, 300);
    await t.ensureVisible(f);
    await t.pump();
  }

  group('Hedefi elle ayarla', () {
    testWidgets('Ayarlar → kalori ±50, makro toplamı %100, kalıcı; Otomatiğe dön', (
      t,
    ) async {
      await ac(t);
      final otomatik = c.read(dailyPlanProvider)!.targetKcal;
      expect(c.read(dailyPlanProvider)!.isManual, isFalse);

      await git(t, '/ayarlar');
      await gor(t, find.text('Hedefi elle ayarla'));
      await t.tap(find.text('Hedefi elle ayarla'));
      await bekle(t);
      expect(find.text('Toplam %100'), findsOneWidget);

      // Kalori +50 × 2
      await t.tap(find.byTooltip('Kaloriyi artır'));
      await t.pump();
      await t.tap(find.byTooltip('Kaloriyi artır'));
      await t.pump();
      // Protein +5 → diğerleri toplamı %100'de tutmak için ayarlanır
      await t.tap(find.byTooltip('Protein yüzdesini artır'));
      await t.pump();
      await t.tap(find.text('Kaydet'));
      await bekle(t);

      final m = c.read(profileProvider)!.manualGoal!;
      expect(m.kcal, otomatik + 100);
      expect(m.split.proteinPct + m.split.carbsPct + m.split.fatPct, 100);
      expect(m.split.proteinPct, 25);
      final plan = c.read(dailyPlanProvider)!;
      expect(plan.isManual, isTrue);
      expect(plan.targetKcal, otomatik + 100);
      expect(find.textContaining('Elle'), findsWidgets);

      // Otomatiğe dön
      await t.tap(find.text('Hedefi elle ayarla'));
      await bekle(t);
      await t.tap(find.text('Otomatiğe dön'));
      await bekle(t);
      expect(c.read(profileProvider)!.manualGoal, isNull);
      expect(c.read(dailyPlanProvider)!.isManual, isFalse);
      expect(c.read(dailyPlanProvider)!.targetKcal, otomatik);

      await kapat(t);
    });

    testWidgets('kalori alt sınırın (kadın 1200) altına inmez', (t) async {
      await ac(t);
      await t.runAsync(
        () => c
            .read(profileProvider.notifier)
            .setManualGoal(
              const ManualGoal(kcal: 1200, split: MacroSplit.standard),
            ),
      );
      await bekle(t);
      await git(t, '/ayarlar');
      await gor(t, find.text('Hedefi elle ayarla'));
      await t.tap(find.text('Hedefi elle ayarla'));
      await bekle(t);

      final azalt = find.widgetWithIcon(IconButton, Icons.remove_rounded);
      // İlk remove düğmesi kalori satırındadır.
      expect(t.widget<IconButton>(azalt.first).onPressed, isNull);
      expect(find.textContaining('En az 1.200 kcal'), findsOneWidget);

      await kapat(t);
    });

    testWidgets('onay ekranı: 3 makro kartı, Su satırı, elle ayarla → taslakta kalır', (
      t,
    ) async {
      await ac(t, profilVar: false);
      await t.tap(find.text('Kadın'));
      await t.enterText(find.byType(TextField).at(0), '31');
      await t.enterText(find.byType(TextField).at(1), '168');
      await t.enterText(find.byType(TextField).at(2), '62');
      await t.pump();
      await t.tap(find.text('Devam'));
      await bekle(t, 10);
      await t.tap(find.text('Hesapla'));
      await bekle(t);

      expect(find.text('Protein'), findsWidgets);
      expect(find.text('Karbonhidrat'), findsWidgets);
      expect(find.text('Yağ'), findsWidgets);
      expect(find.textContaining('Su: 2.000 ml'), findsOneWidget);

      await t.tap(find.text('Hedefi elle ayarla'));
      await bekle(t);
      await t.tap(find.byTooltip('Kaloriyi artır'));
      await t.pump();
      await t.tap(find.text('Kaydet'));
      await bekle(t);
      expect(find.text('Elle ayarlandı'), findsWidgets);
      // Başla'ya kadar profil kaydedilmedi (B7).
      expect(c.read(profileProvider), isNull);

      await t.tap(find.text('Başla'));
      await bekle(t);
      expect(c.read(profileProvider)!.manualGoal, isNotNull);
      expect(c.read(dailyPlanProvider)!.isManual, isTrue);

      await kapat(t);
    });
  });

  group('B6/B8: alanlar', () {
    testWidgets('onboarding: zorunlu alan boşken Devam pasif; blur\'da satır içi hata', (
      t,
    ) async {
      await ac(t, profilVar: false);
      final devam = find.widgetWithText(FilledButton, 'Devam');
      expect(t.widget<FilledButton>(devam).onPressed, isNull);

      await t.tap(find.byType(TextField).at(0));
      await t.pump();
      await t.tap(find.byType(TextField).at(1));
      await t.pump();
      expect(find.text('Bu alan boş bırakılamaz.'), findsWidgets);

      await kapat(t);
    });

    testWidgets('onboarding kilo alanı: "-" yutulmaz, "Negatif değer girilemez."', (
      t,
    ) async {
      await ac(t, profilVar: false);
      await t.enterText(find.byType(TextField).at(2), '-5');
      await t.pump();
      expect(find.text('Negatif değer girilemez.'), findsOneWidget);

      await kapat(t);
    });

    testWidgets('Geçmiş → Kilo ekle: "-" yutulmaz, satır içi hata; kayıt yazılmaz', (
      t,
    ) async {
      await ac(t);
      // Boş geçmişte kilo kartı görünmez; önce bir kayıt ekle.
      await t.runAsync(
        () => c.read(diaryActionsProvider).add(
          date: c.read(todayProvider),
          mealType: MealType.lunch,
          foodId: c.read(allFoodsProvider).first.id,
          amount: 100,
          unit: FoodUnit.gram,
        ),
      );
      await bekle(t);
      await git(t, '/gecmis');
      await gor(t, find.text('Kilo ekle'));
      await t.tap(find.text('Kilo ekle'));
      await bekle(t);
      await t.enterText(find.byType(TextField).last, '-60');
      await t.pump();
      expect(find.text('Negatif değer girilemez.'), findsOneWidget);
      await t.tap(find.text('Kaydet'));
      await bekle(t);
      expect(find.text('Negatif değer girilemez.'), findsOneWidget);
      expect(c.read(weightLogsProvider), isEmpty);

      await kapat(t);
    });

    testWidgets('Besin ekle → miktar alanında "-": satır içi hata', (t) async {
      await ac(t);
      c.read(routerProvider).push('/ekle?ogun=breakfast');
      await bekle(t);
      await t.enterText(find.byType(TextField).first, 'yumurta');
      await bekle(t, 300);
      await t.tap(find.textContaining('haşlanmış').first);
      await bekle(t);
      await t.enterText(find.widgetWithText(TextField, 'Miktar'), '-2');
      await t.pump();
      expect(find.text('Negatif değer girilemez.'), findsOneWidget);

      await kapat(t);
    });

    testWidgets('su sayacı: 10.000 ml sınırında "+250 ml" pasif + açıklama', (t) async {
      await ac(t);
      final bugun = c.read(todayProvider);
      await t.runAsync(() async {
        for (var i = 0; i < 4; i++) {
          await c.read(waterActionsProvider).add(bugun, 2450);
        }
      });
      await bekle(t);
      await gor(t, find.text('+250 ml'));
      final dugme = find.ancestor(
        of: find.text('+250 ml'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(t.widget<FilledButton>(dugme).onPressed, isNull);
      expect(find.textContaining('10.000 ml'), findsWidgets);
      expect(c.read(waterTotalProvider(bugun)), 9800);

      await kapat(t);
    });
  });

  group('B4/B5: besin ekle satırları', () {
    testWidgets('"+" geçmişi olmayan besinde de hemen ekler; "⋮" özel besinde menü açar', (
      t,
    ) async {
      await ac(t);
      final bugun = c.read(todayProvider);
      await t.runAsync(
        () => c
            .read(foodActionsProvider)
            .saveCustom(
              Food.custom(
                id: '',
                name: 'Deneme Ekmek',
                kcal: 250,
                protein: 8,
                carbs: 50,
                fat: 2,
                servings: const [],
              ),
            ),
      );
      await bekle(t);

      c.read(routerProvider).push('/ekle?ogun=breakfast');
      await bekle(t);
      await t.tap(find.text('Özel besinlerim'));
      await bekle(t);

      // B5: görünür ⋮ düğmesi (uzun basış gerekmez) → Düzenle / Sil
      expect(find.byTooltip('Seçenekler: Deneme Ekmek'), findsOneWidget);
      await t.tap(find.byTooltip('Seçenekler: Deneme Ekmek'));
      await bekle(t);
      expect(find.text('Düzenle'), findsOneWidget);
      expect(find.text('Sil'), findsOneWidget);
      await t.tapAt(const Offset(180, 40)); // menüyü kapat
      await bekle(t);

      // B4: "+" sheet açmadan ekler, snackbar "Geri al".
      expect(c.read(dayTotalsProvider(bugun)).kcal, 0);
      await t.tap(find.byTooltip('Hızlı ekle: Deneme Ekmek'));
      await bekle(t);
      expect(c.read(dayTotalsProvider(bugun)).kcal, 250);
      expect(find.text('Geri al'), findsOneWidget);

      await t.tap(find.text('Geri al'));
      await bekle(t);
      expect(c.read(dayTotalsProvider(bugun)).kcal, 0);

      await kapat(t);
    });
  });

  group('B2/B3: gün görünümü', () {
    testWidgets('geçmiş gün aşımı: "O gün hedefini N kcal aştın."', (t) async {
      await ac(t);
      final dun = c.read(todayProvider).subtract(const Duration(days: 1));
      final yumurta = c.read(allFoodsProvider).firstWhere(
        (f) => f.kcal > 100,
      );
      await t.runAsync(
        () => c
            .read(diaryActionsProvider)
            .add(
              date: dateOnly(dun),
              mealType: MealType.lunch,
              foodId: yumurta.id,
              amount: 4000,
              unit: FoodUnit.gram,
            ),
      );
      await bekle(t);
      await git(t, '/gun/${dayKey(dun)}');
      expect(find.textContaining('O gün hedefini'), findsOneWidget);
      expect(find.textContaining('Bugünkü hedefini'), findsNothing);
      expect(find.textContaining('kcal aştın'), findsOneWidget);

      await kapat(t);
    });

    testWidgets('360×800: "Besin ekle" şeridi hiçbir düğmeyi örtmez; "Hedefin %N" var', (
      t,
    ) async {
      await ac(t);
      Finder dugme(String metin) => find.ancestor(
        of: find.text(metin),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      );
      final seritUst = t.getTopLeft(dugme('Besin ekle')).dy;
      // Liste şeridin üstünde biter: içerikteki hiçbir düğme şeridin altında kalmaz.
      final plus = dugme('+250 ml');
      await gor(t, plus);
      expect(t.getBottomLeft(plus).dy, lessThanOrEqualTo(seritUst + 0.5));
      await t.tap(plus);
      await bekle(t, 40);
      expect(c.read(waterTotalProvider(c.read(todayProvider))), 250);

      await t.scrollUntilVisible(find.text('Hedefin'), -300);
      expect(find.text('Hedefin'), findsOneWidget);

      await kapat(t);
    });
  });

  group('B1: hareket azaltma', () {
    testWidgets('reducedMotion açıkken MediaQuery.disableAnimations true', (t) async {
      await ac(t);
      final ctx = t.element(find.byType(Scaffold).first);
      expect(MediaQuery.disableAnimationsOf(ctx), isFalse);

      reducedMotion.value = true;
      await t.pump();
      final ctx2 = t.element(find.byType(Scaffold).first);
      expect(MediaQuery.disableAnimationsOf(ctx2), isTrue);

      reducedMotion.value = false;
      await t.pump();
      await kapat(t);
    });
  });

  group('B8: özel besin', () {
    testWidgets('ad en çok 60 karakter; tutarsız makro uyarısı hesap/girilen kcal ile', (
      t,
    ) async {
      await ac(t);
      c.read(routerProvider).push('/ozel-besin');
      await bekle(t);

      await t.enterText(find.byType(TextField).at(0), 'a' * 80);
      await t.pump();
      expect(
        t.widget<TextField>(find.byType(TextField).at(0)).controller!.text.length,
        60,
      );

      await t.enterText(find.byType(TextField).at(1), '100'); // kcal
      await t.enterText(find.byType(TextField).at(2), '30'); // protein
      await t.enterText(find.byType(TextField).at(3), '30'); // karb
      await t.enterText(find.byType(TextField).at(4), '10'); // yağ → 330
      await t.pump();
      expect(find.textContaining('330'), findsWidgets);

      await kapat(t);
    });
  });
}
