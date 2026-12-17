import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  final d1 = DateTime(2026, 3, 1);
  final d2 = DateTime(2026, 3, 2);

  group('Besin hesabı', () {
    test('gram: 100 g beyaz peynir = 265 kcal', () {
      final f = env.foods.byId('peynir_beyaz')!;
      expect(f.nutritionFor(100, FoodUnit.gram).kcal, closeTo(265, 1e-9));
    });
    test('porsiyon: 2 x 1 kase (250 g) mercimek çorbası = 270 kcal', () {
      final f = env.foods.byId('mercimek_corbasi')!;
      final n = f.nutritionFor(2, FoodUnit.portion, servingName: '1 kase');
      expect(n.kcal, closeTo(270, 1e-9));
      expect(n.protein, closeTo(13, 1e-9));
    });
    test('adet: 3 yumurta = 150 g', () {
      final f = env.foods.byId('yumurta_tam')!;
      expect(f.gramsFor(3, FoodUnit.piece), 150);
    });
    test('porsiyonu olmayan birim → sıfır besin değeri', () {
      final f = env.foods.byId('elma')!;
      expect(f.nutritionFor(1, FoodUnit.portion), Nutrition.zero);
    });
  });

  group('DiaryRepository', () {
    test('kayıt eklenir, yalnız kendi gününde listelenir', () async {
      await env.diary.add(
          date: d1,
          mealType: MealType.breakfast,
          foodId: 'yumurta_tam',
          amount: 2,
          unit: FoodUnit.piece);
      await env.diary.add(
          date: d2,
          mealType: MealType.lunch,
          foodId: 'elma',
          amount: 1,
          unit: FoodUnit.piece);
      expect(env.diary.entriesForDay(d1).map((e) => e.foodId), ['yumurta_tam']);
      expect(env.diary.entriesForDay(d2).map((e) => e.foodId), ['elma']);
      expect(env.diary.entriesForDay(DateTime(2026, 3, 3)), isEmpty);
    });

    test('saat bilgisi gün anahtarını bozmaz', () async {
      await env.diary.add(
          date: DateTime(2026, 3, 1, 23, 59),
          mealType: MealType.snack,
          foodId: 'elma',
          amount: 100,
          unit: FoodUnit.gram);
      expect(env.diary.entriesForDay(DateTime(2026, 3, 1, 0, 1)), hasLength(1));
    });

    test('günlük toplam = kayıtların toplamı', () async {
      await env.diary.add(
          date: d1,
          mealType: MealType.breakfast,
          foodId: 'peynir_beyaz',
          amount: 100,
          unit: FoodUnit.gram); // 265
      await env.diary.add(
          date: d1,
          mealType: MealType.lunch,
          foodId: 'mercimek_corbasi',
          amount: 2,
          unit: FoodUnit.portion,
          servingName: '1 kase'); // 270
      final t = env.diary.totalsForDay(d1);
      expect(t.kcal, closeTo(535, 1e-9));
      expect(t.protein, closeTo(14.2 + 13, 1e-9));
      final byMeal = env.diary.totalsByMeal(d1);
      expect(byMeal[MealType.breakfast]!.kcal, closeTo(265, 1e-9));
      expect(byMeal[MealType.lunch]!.kcal, closeTo(270, 1e-9));
      expect(byMeal.containsKey(MealType.dinner), isFalse);
    });

    test('boş günün toplamı sıfır', () {
      expect(env.diary.totalsForDay(d1), Nutrition.zero);
    });

    test('aralık toplamı: kaydı olmayan gün 0 ile gelir', () async {
      await env.diary.add(
          date: d1,
          mealType: MealType.snack,
          foodId: 'peynir_beyaz',
          amount: 100,
          unit: FoodUnit.gram);
      final r = env.diary.totalsForRange(d1, DateTime(2026, 3, 3));
      expect(r.length, 3);
      expect(r[d1]!.kcal, closeTo(265, 1e-9));
      expect(r[d2]!.kcal, 0);
    });

    test('güncelleme miktarı değiştirir; gün değişince taşır', () async {
      final e = await env.diary.add(
          date: d1,
          mealType: MealType.snack,
          foodId: 'peynir_beyaz',
          amount: 100,
          unit: FoodUnit.gram);
      await env.diary.update(e.copyWith(amount: 50));
      expect(env.diary.totalsForDay(d1).kcal, closeTo(132.5, 1e-9));
      await env.diary.update(e.copyWith(date: d2, amount: 50));
      expect(env.diary.entriesForDay(d1), isEmpty);
      expect(env.diary.entriesForDay(d2), hasLength(1));
    });

    test('silme', () async {
      final e = await env.diary.add(
          date: d1,
          mealType: MealType.snack,
          foodId: 'elma',
          amount: 100,
          unit: FoodUnit.gram);
      await env.diary.delete(e);
      expect(env.diary.entriesForDay(d1), isEmpty);
    });

    test('geçersiz miktar reddedilir', () async {
      for (final amount in [0.0, -3.0, double.nan, 99999.0]) {
        await expectLater(
            env.diary.add(
                date: d1,
                mealType: MealType.snack,
                foodId: 'elma',
                amount: amount,
                unit: FoodUnit.gram),
            throwsA(isA<ValidationException>()),
            reason: '$amount');
      }
      expect(env.diary.entriesForDay(d1), isEmpty);
    });

    test('silinmiş özel besin toplamı bozmaz (0 sayılır)', () async {
      final f = await env.foods.saveCustom(Food.custom(
          id: '', name: 'Geçici', kcal: 200, protein: 1, carbs: 1, fat: 1));
      await env.diary.add(
          date: d1,
          mealType: MealType.snack,
          foodId: f.id,
          amount: 100,
          unit: FoodUnit.gram);
      expect(env.diary.totalsForDay(d1).kcal, closeTo(200, 1e-9));
      await env.foods.deleteCustom(f.id);
      expect(env.diary.totalsForDay(d1).kcal, 0);
    });
  });

  group('Su ve kilo', () {
    test('su toplamı günlere göre', () async {
      await env.water.add(d1, 250);
      await env.water.add(d1, 500);
      await env.water.add(d2, 200);
      expect(env.water.totalMlForDay(d1), 750);
      expect(env.water.totalMlForDay(d2), 200);
    });
    test('geçersiz su miktarı reddedilir', () async {
      await expectLater(env.water.add(d1, 0), throwsA(isA<ValidationException>()));
      await expectLater(
          env.water.add(d1, -100), throwsA(isA<ValidationException>()));
      await expectLater(
          env.water.add(d1, 6000), throwsA(isA<ValidationException>()));
    });
    test('su kaydı silinir', () async {
      final l = await env.water.add(d1, 250);
      await env.water.delete(l);
      expect(env.water.totalMlForDay(d1), 0);
    });
    test('kilo: günde tek kayıt (üzerine yazar), tarih sıralı', () async {
      await env.weights.put(d2, 70.5);
      await env.weights.put(d1, 71.0);
      await env.weights.put(d1, 70.8);
      final all = env.weights.all();
      expect(all.map((l) => l.kg), [70.8, 70.5]);
      expect(env.weights.latest()!.kg, 70.5);
      expect(env.weights.forDay(d1)!.kg, 70.8);
    });
    test('geçersiz kilo reddedilir', () async {
      await expectLater(
          env.weights.put(d1, 5), throwsA(isA<ValidationException>()));
      await expectLater(
          env.weights.put(d1, 500), throwsA(isA<ValidationException>()));
      expect(env.weights.all(), isEmpty);
    });
  });

  group('ProfileRepository', () {
    const p = UserProfile(
        sex: Sex.female,
        birthYear: 1995,
        heightCm: 168,
        weightKg: 62,
        activity: ActivityLevel.light,
        goal: Goal.lose);
    test('kaydet / oku', () async {
      expect(env.profiles.load(), isNull);
      await env.profiles.save(p, now: DateTime(2026, 1, 1));
      expect(env.profiles.load()!.toJson(), p.toJson());
    });
    test('geçersiz profil kaydedilmez', () async {
      await expectLater(
          env.profiles.save(p.copyWith(heightCm: 80), now: DateTime(2026, 1, 1)),
          throwsA(isA<ValidationException>()));
      expect(env.profiles.load(), isNull);
    });
  });
}
