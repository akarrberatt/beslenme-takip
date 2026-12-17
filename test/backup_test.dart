import 'dart:convert';
import 'dart:io';

import 'package:beslenme_takip/data/app_storage.dart';
import 'package:beslenme_takip/data/profile_repository.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// 'olusturma' damgası dışındaki içerik.
Map<String, dynamic> content(TestEnv e) =>
    Map<String, dynamic>.from(e.backup.exportMap())..remove('olusturma');

Future<void> fill(TestEnv env) async {
  final day = DateTime(2026, 3, 1);
  await env.profiles.save(
      const UserProfile(
          sex: Sex.male,
          birthYear: 1990,
          heightCm: 180,
          weightKg: 82,
          activity: ActivityLevel.moderate,
          goal: Goal.lose,
          macroSplit: MacroSplit(carbsPct: 40, proteinPct: 30, fatPct: 30)),
      now: DateTime(2026, 3, 1));
  final custom = await env.foods.saveCustom(Food.custom(
      id: 'ozel_borek',
      name: 'Annemin böreği',
      kcal: 280,
      protein: 9,
      carbs: 30,
      fat: 14,
      servings: const [Serving(unit: FoodUnit.piece, name: '1 dilim', grams: 90)]));
  await env.diary.add(
      date: day,
      mealType: MealType.breakfast,
      foodId: 'yumurta_tam',
      amount: 2,
      unit: FoodUnit.piece);
  await env.diary.add(
      date: day,
      mealType: MealType.dinner,
      foodId: custom.id,
      amount: 1.5,
      unit: FoodUnit.piece,
      servingName: '1 dilim');
  await env.water.add(day, 300);
  await env.water.add(day, 500);
  await env.weights.put(day, 81.6);
  await env.weights.put(DateTime(2026, 3, 8), 81.0);
}

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  test('dışa aktarılan JSON geçerli ve Türkçe karakterleri korur', () async {
    await fill(env);
    final json = env.backup.exportJson();
    final m = jsonDecode(json) as Map<String, dynamic>;
    expect(m['surum'], 1);
    expect((m['gunluk'] as List), hasLength(2));
    expect((m['su'] as List), hasLength(2));
    expect((m['kilo'] as List), hasLength(2));
    expect(json, contains('Annemin böreği'));
  });

  test('dışa aktar → sıfırla → geri oku: veri birebir aynı', () async {
    await fill(env);
    final before = content(env);
    final json = env.backup.exportJson();

    await env.backup.resetAll();
    expect(env.profiles.load(), isNull);
    expect(env.foods.customFoods, isEmpty);
    expect(env.diary.all(), isEmpty);
    expect(env.water.all(), isEmpty);
    expect(env.weights.all(), isEmpty);

    await env.backup.importJson(json);
    expect(content(env), before);
    expect(env.diary.totalsForDay(DateTime(2026, 3, 1)).kcal,
        closeTo(143 * 1.0 + 280 * 1.5 * 0.9, 1e-6)); // 2 yumurta(100 g) + 135 g börek
    expect(env.water.totalMlForDay(DateTime(2026, 3, 1)), 800);
  });

  test('geri yükleme mevcut veriyi değiştirir (birleştirmez)', () async {
    await fill(env);
    final json = env.backup.exportJson();
    await env.water.add(DateTime(2026, 3, 5), 999);
    await env.backup.importJson(json);
    expect(env.water.totalMlForDay(DateTime(2026, 3, 5)), 0);
  });

  test('veri kutuları kapanıp yeniden açılınca kalıcıdır', () async {
    await fill(env);
    final before = content(env);
    await env.storage.close();
    final reopened = await AppStorage.open(path: env.dir.path);
    final profiles = ProfileRepository(reopened.profile);
    expect(profiles.load()!.toJson(), jsonDecode(jsonEncode(before['profil'])));
    expect(reopened.diary.length, 2);
    expect(reopened.water.length, 2);
    expect(reopened.weight.length, 2);
    expect(reopened.customFoods.length, 1);
    await reopened.close();
    // tearDown storage.close()'u tekrar çağırır; kapalı kutuda zararsızdır.
  });

  test('bozuk JSON: FormatException, mevcut veri korunur', () async {
    await fill(env);
    final before = content(env);
    for (final bad in [
      'bu json değil',
      '[]',
      '{"surum": 99}',
      '{"surum": 1, "gunluk": [{"id": "x"}]}',
    ]) {
      await expectLater(env.backup.importJson(bad), throwsA(anything),
          reason: bad);
      expect(content(env), before, reason: 'veri bozulmamalı: $bad');
    }
  });

  test('geçersiz değerli kayıt: yazmadan önce reddedilir, veri korunur', () async {
    await fill(env);
    final before = content(env);
    final m = jsonDecode(env.backup.exportJson()) as Map<String, dynamic>;
    (m['su'] as List).first['ml'] = -50;
    await expectLater(
        env.backup.importJson(jsonEncode(m)), throwsA(isA<FormatException>()));
    expect(content(env), before);
  });

  test('sıfırlama her şeyi siler, paket içi besinler yerinde kalır', () async {
    await fill(env);
    await env.backup.resetAll();
    expect(content(env)['profil'], isNull);
    expect(env.foods.builtIn.length, greaterThanOrEqualTo(150));
    expect(env.foods.byId('elma'), isNotNull);
  });

  test('boş veri dışa aktarılıp geri okunabilir', () async {
    final json = env.backup.exportJson();
    await env.backup.importJson(json);
    expect(env.diary.all(), isEmpty);
  });

  test('temp klasörü gerçekten kullanılıyor (Hive dosyaları var)', () async {
    await fill(env);
    expect(env.dir.listSync().whereType<File>(), isNotEmpty);
  });
}
