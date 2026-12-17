import 'dart:convert';

import 'package:beslenme_takip/data/water_repository.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// BESLENME-05: "Hedefi elle ayarla" alanı + QA düzeltmelerinin alan/veri katmanı.
void main() {
  final now = DateTime(2026, 11, 24);
  const kadin = UserProfile(
    sex: Sex.female,
    birthYear: 1996,
    heightCm: 165,
    weightKg: 60,
    activity: ActivityLevel.moderate,
    goal: Goal.lose,
  );

  group('elle hedef (domain)', () {
    test('otomatik plan değişmez; isManual false', () {
      final p = CalorieCalculator.plan(kadin, now: now);
      expect(p.isManual, isFalse);
      expect(p.targetKcal, 1546);
    });

    test('elle hedef planın yerine geçer: kcal + makro gramları', () {
      final p = CalorieCalculator.plan(
          kadin.copyWith(
              manualGoal: const ManualGoal(
                  kcal: 1800,
                  split: MacroSplit(proteinPct: 30, carbsPct: 40, fatPct: 30))),
          now: now);
      expect(p.isManual, isTrue);
      expect(p.targetKcal, 1800);
      expect(p.floorApplied, isFalse);
      expect(p.macros.proteinG, closeTo(1800 * .30 / 4, 1e-9));
      expect(p.macros.carbsG, closeTo(1800 * .40 / 4, 1e-9));
      expect(p.macros.fatG, closeTo(1800 * .30 / 9, 1e-9));
      // BMR/TDEE bilgi için yine hesaplanır.
      expect(p.tdee, closeTo(CalorieCalculator.plan(kadin, now: now).tdee, 1e-9));
    });

    test('alt sınırın altı ve üst sınırın üstü reddedilir (cinsiyete göre)', () {
      ManualGoal g(int k) => ManualGoal(kcal: k);
      expect(kadin.copyWith(manualGoal: g(1199)).validate(now: now),
          contains('manualKcal'));
      expect(kadin.copyWith(manualGoal: g(1200)).validate(now: now), isEmpty);
      expect(kadin.copyWith(manualGoal: g(6000)).validate(now: now), isEmpty);
      expect(kadin.copyWith(manualGoal: g(6001)).validate(now: now),
          contains('manualKcal'));
      final erkek = kadin.copyWith(sex: Sex.male, manualGoal: g(1450));
      expect(erkek.validate(now: now), contains('manualKcal'));
      expect(erkek.copyWith(manualGoal: g(1500)).validate(now: now), isEmpty);
      expect(() => CalorieCalculator.plan(kadin.copyWith(manualGoal: g(900)), now: now),
          throwsA(isA<ValidationException>()));
    });

    test('toplamı 100 olmayan elle makro reddedilir', () {
      final p = kadin.copyWith(
          manualGoal: const ManualGoal(
              kcal: 1800, split: MacroSplit(proteinPct: 30, carbsPct: 40, fatPct: 40)));
      expect(p.validate(now: now), contains('manualSplit'));
    });

    test('JSON gidiş-dönüş; alan yoksa (eski kayıt) null', () {
      final p = kadin.copyWith(manualGoal: const ManualGoal(kcal: 1700));
      final back = UserProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(jsonEncode(p.toJson())) as Map));
      expect(back, p);
      expect(back.manualGoal!.kcal, 1700);
      final eski = Map<String, dynamic>.from(kadin.toJson());
      expect(UserProfile.fromJson(eski).manualGoal, isNull);
      expect(kadin.toJson().containsKey('manualGoal'), isFalse);
    });

    test('copyWith: clearManualGoal "otomatiğe dön"', () {
      final p = kadin.copyWith(manualGoal: const ManualGoal(kcal: 1700));
      expect(p.copyWith(clearManualGoal: true).manualGoal, isNull);
      expect(p.copyWith(goal: Goal.gain).manualGoal, isNotNull);
    });
  });

  group('MacroSplit.withPct', () {
    test('toplam her zaman 100, adım 5, sınırlar 10..80', () {
      for (final m in Macro.values) {
        for (var v = 0; v <= 100; v += 1) {
          final s = MacroSplit.standard.withPct(m, v);
          expect(s.isValid, isTrue, reason: '$m $v -> $s');
          for (final x in [s.proteinPct, s.carbsPct, s.fatPct]) {
            expect(x, inInclusiveRange(MacroSplit.minPct, MacroSplit.maxPct));
            expect(x % 5, 0);
          }
        }
      }
    });

    test('protein 20→25: fark karb/yağdan oranla alınır', () {
      final s = MacroSplit.standard.withPct(Macro.protein, 25);
      expect(s.proteinPct, 25);
      expect(s.carbsPct + s.fatPct, 75);
      expect(s.carbsPct, greaterThan(s.fatPct));
    });
  });

  group('veri katmanı', () {
    late TestEnv env;
    setUp(() async => env = await TestEnv.create());
    tearDown(() => env.dispose());

    test('elle hedef profille birlikte kalıcı; yedekten geri gelir', () async {
      final p = kadin.copyWith(
          manualGoal: const ManualGoal(
              kcal: 1750,
              split: MacroSplit(proteinPct: 30, carbsPct: 40, fatPct: 30)));
      await env.profiles.save(p, now: now);
      expect(env.profiles.load(), p);

      final yedek = env.backup.exportJson(now: now);
      await env.profiles.clear();
      expect(env.profiles.load(), isNull);
      await env.backup.importJson(yedek);
      expect(env.profiles.load()!.manualGoal!.kcal, 1750);
    });

    test('geçersiz elle hedef kaydedilmez', () async {
      expect(
          () => env.profiles
              .save(kadin.copyWith(manualGoal: const ManualGoal(kcal: 1000)), now: now),
          throwsA(isA<ValidationException>()));
      expect(env.profiles.load(), isNull);
    });

    test('dışa aktarma zaman damgası UTC ISO (Z\'li)', () {
      final map = env.backup.exportMap(now: DateTime(2026, 11, 24, 18, 52, 7));
      final damga = map['olusturma'] as String;
      expect(damga.endsWith('Z'), isTrue, reason: damga);
      expect(DateTime.parse(damga).isUtc, isTrue);
    });

    test('su: günlük toplam 10.000 ml üstüne çıkamaz', () async {
      final WaterRepository w = env.water;
      final gun = DateTime(2026, 11, 24);
      for (var i = 0; i < 4; i++) {
        await w.add(gun, 2500);
      }
      expect(w.totalMlForDay(gun), 10000);
      await expectLater(() => w.add(gun, 1), throwsA(isA<ValidationException>()));
      expect(w.totalMlForDay(gun), 10000);
      // Başka gün etkilenmez.
      await w.add(DateTime(2026, 11, 23), 250);
    });

    test('özel besin adı en fazla 60 karakter', () async {
      Food f(String ad) => Food.custom(
          id: '', name: ad, kcal: 100, protein: 5, carbs: 10, fat: 3);
      await env.foods.saveCustom(f('a' * 60));
      await expectLater(() => env.foods.saveCustom(f('a' * 61)),
          throwsA(isA<ValidationException>()));
    });
  });
}
