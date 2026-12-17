import 'dart:io';

import 'package:beslenme_takip/app.dart';
import 'package:beslenme_takip/data/providers.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:beslenme_takip/ui/format.dart';
import 'package:beslenme_takip/ui/providers/ui_providers.dart';
import 'package:beslenme_takip/ui/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uçtan uca widget testleri: gerçek Hive (geçici klasör), gerçek besin JSON'u,
/// gerçek yönlendirici. Depolama gerçek G/Ç yaptığından yazma bekleyen adımlar
/// `tester.runAsync` ile gerçek zamanda beklenir.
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

  /// Gerçek G/Ç'nin bitmesini bekler, sonra kareleri ilerletir.
  Future<void> bekle(WidgetTester t, [int ms = 80]) async {
    await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  Future<void> ac(WidgetTester t, {bool profilVar = true}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    dir = (await t.runAsync(
        () => Directory.systemTemp.createTemp('beslenme_ui_')))!;
    final overrides =
        (await t.runAsync(() => bootstrapOverrides(storagePath: dir.path)))!;
    await t.pumpWidget(ProviderScope(
      overrides: overrides,
      child: const BeslenmeTakipApp(),
    ));
    c = ProviderScope.containerOf(t.element(find.byType(BeslenmeTakipApp)));
    if (profilVar) {
      await t.runAsync(() => c.read(profileProvider.notifier).save(profil));
    }
    await bekle(t);
  }

  /// Kutuları kapatır. Yazmalar sahte-zamanlı (fake async) bölgede başladığından
  /// kapanış devamları da kare ilerletilerek (pump) yürütülmelidir; yalnız
  /// `runAsync` ile beklemek kilitlenir.
  Future<void> kapat(WidgetTester t) async {
    final storage = c.read(appStorageProvider);
    await t.pumpWidget(const SizedBox());
    var kapandi = false;
    final kapaniyor = storage.close().then((_) => kapandi = true);
    for (var i = 0; i < 100 && !kapandi; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    await kapaniyor;
    expect(kapandi, isTrue, reason: 'Hive kutuları kapanmadı');
    await t.runAsync(() => dir.delete(recursive: true));
  }

  testWidgets('ilk açılış: profil yoksa onboarding; 3 adım → Bugün',
      (t) async {
    await ac(t, profilVar: false);

    expect(find.text('Seni tanıyalım'), findsOneWidget);
    expect(find.text('Adım 1 / 3'), findsOneWidget);
    // Alt çubuk onboarding'de görünmez.
    expect(find.byType(NavigationBar), findsNothing);

    // Eksik alanla ilerlenmez.
    await t.tap(find.text('Devam'));
    await bekle(t, 10);
    expect(find.text('Adım 1 / 3'), findsOneWidget);

    await t.tap(find.text('Kadın'));
    await t.enterText(find.byType(TextField).at(0), '31');
    await t.enterText(find.byType(TextField).at(1), '168');
    await t.enterText(find.byType(TextField).at(2), '62,5');
    await t.pump();
    await t.tap(find.text('Devam'));
    await bekle(t, 10);
    expect(find.text('Adım 2 / 3'), findsOneWidget);

    await t.tap(find.text('Hesapla'));
    await bekle(t);
    expect(find.text('Adım 3 / 3'), findsOneWidget);

    // B7: Hesapla profili KAYDETMEZ; yalnız son adımdaki Başla kaydeder.
    expect(c.read(profileProvider), isNull);
    expect(find.text('Hedefi elle ayarla'), findsOneWidget);
    expect(find.text('Su: 2.000 ml'), findsOneWidget);

    await t.tap(find.text('Başla'));
    await bekle(t);
    expect(c.read(profileProvider)!.weightKg, 62.5);
    // Gösterilen hedef yalnız Deniz'in planından gelir.
    final plan = c.read(dailyPlanProvider)!;
    expect(plan.isManual, isFalse);
    expect(find.text('Bugün'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Seni tanıyalım'), findsNothing);

    await kapat(t);
  });

  testWidgets('besin ekle → Bugün toplamı artar', (t) async {
    await ac(t);
    final plan = c.read(dailyPlanProvider)!;
    final bugun = c.read(todayProvider);
    expect(c.read(dayTotalsProvider(bugun)).kcal, 0);
    expect(find.text(fmtInt(plan.targetKcal)), findsWidgets);

    c.read(routerProvider).push('/ekle?ogun=breakfast');
    await bekle(t);
    expect(find.text('Kahvaltı ekle'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, 'yumurta');
    await bekle(t, 300); // 150 ms arama gecikmesi
    await t.tap(find.textContaining('haşlanmış').first);
    await bekle(t);
    expect(find.text('Kahvaltıya ekle'), findsOneWidget);
    await t.tap(find.text('Kahvaltıya ekle'));
    await bekle(t);

    final toplam = c.read(dayTotalsProvider(bugun)).kcal;
    expect(toplam, greaterThan(0));
    final beklenen = toplam.round();

    // B8: Ekle'den sonra ekran kendiliğinden Bugün'e döner (geri okuna basmaya gerek yok);
    // "Geri al" çubuğu görünür.
    expect(find.text('Kahvaltıya ekle'), findsNothing);
    expect(find.text('Besin ekle'), findsOneWidget);
    expect(find.text('Geri al'), findsOneWidget);
    expect(find.text('Alınan'), findsOneWidget);
    expect(find.text('${fmtInt(beklenen)} kcal'), findsWidgets);
    expect(find.text(fmtInt(plan.targetKcal - beklenen)), findsOneWidget);
    expect(find.text('Yumurta, haşlanmış'), findsOneWidget);

    await kapat(t);
  });

  testWidgets('su sayacı: üç kez +250 ml → 750 ml, kalıcı', (t) async {
    await ac(t);
    final bugun = c.read(todayProvider);
    expect(c.read(waterTotalProvider(bugun)), 0);

    await t.scrollUntilVisible(find.text('+250 ml'), 300);
    await t.ensureVisible(find.text('+250 ml'));
    await t.pump();
    for (var i = 0; i < 3; i++) {
      await t.tap(find.text('+250 ml'));
      await bekle(t, 40);
    }
    expect(c.read(waterTotalProvider(bugun)), 750);
    expect(find.text('750 / 2.000 ml'), findsOneWidget);

    // Bir bardak azalt.
    await t.tap(find.byTooltip('Bir bardak azalt'));
    await bekle(t, 40);
    expect(c.read(waterTotalProvider(bugun)), 500);
    expect(find.text('500 / 2.000 ml'), findsOneWidget);

    await kapat(t);
  });

  testWidgets('sıfırlama: onay kutusu işaretlenmeden silinmez; onayla ilk açılışa döner',
      (t) async {
    await ac(t);
    final bugun = c.read(todayProvider);
    await t.runAsync(() => c.read(waterActionsProvider).add(bugun, 250));
    expect(c.read(waterTotalProvider(bugun)), 250);

    c.read(routerProvider).go('/ayarlar');
    await bekle(t);
    await t.scrollUntilVisible(find.text('Verilerimi sıfırla'), 300);
    await t.tap(find.text('Verilerimi sıfırla'));
    await bekle(t);
    expect(find.text('Tüm veriler silinsin mi?'), findsOneWidget);

    // Onay kutusu boşken "Evet, sil" pasif.
    final evet = find.widgetWithText(FilledButton, 'Evet, sil');
    expect(t.widget<FilledButton>(evet).onPressed, isNull);

    // Vazgeç: veri yerinde.
    await t.tap(find.text('Vazgeç'));
    await bekle(t);
    expect(find.text('Tüm veriler silinsin mi?'), findsNothing);
    expect(c.read(profileProvider), isNotNull);
    expect(c.read(waterTotalProvider(bugun)), 250);

    // Tekrar aç, onayla.
    await t.tap(find.text('Verilerimi sıfırla'));
    await bekle(t);
    await t.tap(find.text('Anladım'));
    await t.pump();
    expect(t.widget<FilledButton>(evet).onPressed, isNotNull);
    await t.tap(evet);
    for (var i = 0; i < 50 && c.read(profileProvider) != null; i++) {
      await bekle(t, 40);
    }
    await bekle(t, 40); // yönlendirme bir kare sonra uygulanır

    expect(c.read(profileProvider), isNull);
    expect(c.read(waterTotalProvider(bugun)), 0);
    expect(find.text('Seni tanıyalım'), findsOneWidget);

    await kapat(t);
  });
}
