import 'dart:io';

import 'package:beslenme_takip/data/providers.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Provider katmanı: gerçek Hive (geçici klasör) + gerçek asset (rootBundle).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late ProviderContainer c;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beslenme_prov_');
    final overrides = await bootstrapOverrides(storagePath: dir.path);
    c = ProviderContainer(overrides: overrides);
  });

  tearDown(() async {
    final storage = c.read(appStorageProvider);
    c.dispose();
    await storage.close();
    await dir.delete(recursive: true);
  });

  final day = DateTime(2026, 3, 1);

  test('asset yüklenir: 150+ besin, arama provider\'ı çalışır', () {
    expect(c.read(allFoodsProvider).length, greaterThanOrEqualTo(150));
    expect(c.read(foodSearchProvider('cavdar')).map((f) => f.id),
        contains('ekmek_cavdar'));
  });

  test('profil yokken null; kaydedince plan hesaplanır', () async {
    expect(c.read(profileProvider), isNull);
    expect(c.read(dailyPlanProvider), isNull);
    await c.read(profileProvider.notifier).save(const UserProfile(
        sex: Sex.female,
        birthYear: 1996,
        heightCm: 165,
        weightKg: 60,
        activity: ActivityLevel.sedentary,
        goal: Goal.maintain));
    expect(c.read(profileProvider), isNotNull);
    expect(c.read(dailyPlanProvider)!.targetKcal, greaterThan(1200));
  });

  test('geçersiz profil: ValidationException, durum değişmez', () async {
    await expectLater(
        c.read(profileProvider.notifier).save(const UserProfile(
            sex: Sex.male,
            birthYear: 1990,
            heightCm: 50,
            weightKg: 70,
            activity: ActivityLevel.light,
            goal: Goal.maintain)),
        throwsA(isA<ValidationException>()));
    expect(c.read(profileProvider), isNull);
  });

  test('öğün eklenince gün toplamı ve özeti yenilenir', () async {
    final sub = c.listen(dayTotalsProvider(day), (_, __) {});
    expect(c.read(dayTotalsProvider(day)).kcal, 0);
    await c.read(diaryActionsProvider).add(
        date: day,
        mealType: MealType.breakfast,
        foodId: 'peynir_beyaz',
        amount: 100,
        unit: FoodUnit.gram);
    expect(c.read(dayTotalsProvider(day)).kcal, closeTo(265, 1e-9));
    expect(c.read(entriesForDayProvider(day)), hasLength(1));
    final s = c.read(daySummaryProvider(day));
    expect(s.consumed.kcal, closeTo(265, 1e-9));
    expect(s.remainingKcal, isNull); // profil yok
    sub.close();
  });

  test('özet: profil varsa kalan kcal hesaplanır', () async {
    await c.read(profileProvider.notifier).save(const UserProfile(
        sex: Sex.male,
        birthYear: 1990,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.moderate,
        goal: Goal.maintain));
    await c.read(diaryActionsProvider).add(
        date: day,
        mealType: MealType.lunch,
        foodId: 'peynir_beyaz',
        amount: 100,
        unit: FoodUnit.gram);
    final s = c.read(daySummaryProvider(day));
    expect(s.remainingKcal, closeTo(s.plan!.targetKcal - 265, 1e-9));
  });

  test('su ve kilo provider\'ları yazma sonrası yenilenir', () async {
    expect(c.read(waterTotalProvider(day)), 0);
    await c.read(waterActionsProvider).add(day, 250);
    await c.read(waterActionsProvider).add(day, 300);
    expect(c.read(waterTotalProvider(day)), 550);

    expect(c.read(latestWeightProvider), isNull);
    await c.read(weightActionsProvider).put(day, 70.2);
    expect(c.read(latestWeightProvider)!.kg, 70.2);
    expect(c.read(weightLogsProvider), hasLength(1));
  });

  test('özel besin: eklenince aramada, silinince yok', () async {
    final saved = await c.read(foodActionsProvider).saveCustom(Food.custom(
        id: '', name: 'Şipşak Çorba', kcal: 40, protein: 2, carbs: 6, fat: 1));
    expect(c.read(foodSearchProvider('sipsak')).map((f) => f.id),
        contains(saved.id));
    expect(c.read(customFoodsProvider), hasLength(1));
    await c.read(foodActionsProvider).deleteCustom(saved.id);
    expect(c.read(foodSearchProvider('sipsak')), isEmpty);
  });

  test('dışa aktar → sıfırla → içe aktar provider\'ları da yeniler', () async {
    await c.read(waterActionsProvider).add(day, 400);
    await c.read(diaryActionsProvider).add(
        date: day,
        mealType: MealType.snack,
        foodId: 'elma',
        amount: 1,
        unit: FoodUnit.piece);
    final json = c.read(dataActionsProvider).exportJson();

    await c.read(dataActionsProvider).resetAll();
    expect(c.read(waterTotalProvider(day)), 0);
    expect(c.read(entriesForDayProvider(day)), isEmpty);

    await c.read(dataActionsProvider).importJson(json);
    expect(c.read(waterTotalProvider(day)), 400);
    expect(c.read(entriesForDayProvider(day)), hasLength(1));
  });
}
