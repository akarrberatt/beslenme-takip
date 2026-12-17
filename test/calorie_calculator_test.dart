import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 6, 1);

  UserProfile profile({
    Sex sex = Sex.female,
    int birthYear = 1996, // 30 yaş
    double height = 165,
    double weight = 60,
    ActivityLevel activity = ActivityLevel.sedentary,
    Goal goal = Goal.maintain,
    MacroSplit split = MacroSplit.standard,
  }) =>
      UserProfile(
        sex: sex,
        birthYear: birthYear,
        heightCm: height,
        weightKg: weight,
        activity: activity,
        goal: goal,
        macroSplit: split,
      );

  group('BMR (Mifflin-St Jeor)', () {
    test('kadın 30 y, 165 cm, 60 kg = 1320.25', () {
      expect(
          CalorieCalculator.bmr(
              sex: Sex.female, weightKg: 60, heightCm: 165, age: 30),
          closeTo(1320.25, 1e-9));
    });
    test('erkek 30 y, 180 cm, 80 kg = 1780', () {
      expect(
          CalorieCalculator.bmr(
              sex: Sex.male, weightKg: 80, heightCm: 180, age: 30),
          closeTo(1780, 1e-9));
    });
  });

  group('TDEE katsayıları', () {
    test('1.2 / 1.375 / 1.55 / 1.725 / 1.9', () {
      expect([for (final a in ActivityLevel.values) a.factor],
          [1.2, 1.375, 1.55, 1.725, 1.9]);
    });
    test('erkek BMR 1780 x orta aktif = 2759', () {
      expect(CalorieCalculator.tdee(1780, ActivityLevel.moderate),
          closeTo(2759, 1e-9));
    });
  });

  group('hedef ayarı', () {
    test('ver −500, koru 0, al +300', () {
      expect([for (final g in Goal.values) g.deltaKcal], [-500, 0, 300]);
    });
    test('erkek orta aktif: ver 2259, koru 2759, al 3059', () {
      int target(Goal g) => CalorieCalculator.plan(
            profile(
                sex: Sex.male,
                height: 180,
                weight: 80,
                activity: ActivityLevel.moderate,
                goal: g),
            now: now,
          ).targetKcal;
      expect(target(Goal.lose), 2259);
      expect(target(Goal.maintain), 2759);
      expect(target(Goal.gain), 3059);
    });
  });

  group('alt sınır', () {
    test('kadın hedefi 1200 altına inmez', () {
      final plan = CalorieCalculator.plan(
          profile(height: 150, weight: 40, goal: Goal.lose),
          now: now);
      expect(plan.targetKcal, 1200);
      expect(plan.floorApplied, isTrue);
    });
    test('erkek hedefi 1500 altına inmez', () {
      final plan = CalorieCalculator.plan(
          profile(sex: Sex.male, height: 160, weight: 45, goal: Goal.lose),
          now: now);
      expect(plan.targetKcal, 1500);
      expect(plan.floorApplied, isTrue);
    });
    test('alt sınırın üstünde floorApplied false', () {
      final plan = CalorieCalculator.plan(profile(), now: now);
      expect(plan.floorApplied, isFalse);
      expect(plan.targetKcal, (1320.25 * 1.2).round());
    });
  });

  group('makro bölüşümü', () {
    test('varsayılan %50 karb / %20 protein / %30 yağ (2000 kcal)', () {
      final m = CalorieCalculator.macroTargets(2000, MacroSplit.standard);
      expect(m.carbsG, closeTo(250, 1e-9)); // 1000/4
      expect(m.proteinG, closeTo(100, 1e-9)); // 400/4
      expect(m.fatG, closeTo(2000 * 0.3 / 9, 1e-9)); // 66.67
    });
    test('ayarlanabilir: 40/30/30', () {
      final m = CalorieCalculator.macroTargets(
          2000, const MacroSplit(carbsPct: 40, proteinPct: 30, fatPct: 30));
      expect(m.carbsG, closeTo(200, 1e-9));
      expect(m.proteinG, closeTo(150, 1e-9));
    });
    test('plan makroları hedef kcal ile tutarlı', () {
      final p = CalorieCalculator.plan(
          profile(sex: Sex.male, height: 180, weight: 80), now: now);
      final kcal =
          p.macros.proteinG * 4 + p.macros.carbsG * 4 + p.macros.fatG * 9;
      expect(kcal, closeTo(p.targetKcal, 1e-6));
    });
  });

  group('girdi doğrulama', () {
    test('boy 100–250 dışı reddedilir', () {
      expect(profile(height: 99).validate(now: now), contains('heightCm'));
      expect(profile(height: 251).validate(now: now), contains('heightCm'));
      expect(profile(height: 100).validate(now: now), isEmpty);
      expect(profile(height: 250).validate(now: now), isEmpty);
    });
    test('kilo 30–300 dışı reddedilir', () {
      expect(profile(weight: 29).validate(now: now), contains('weightKg'));
      expect(profile(weight: 301).validate(now: now), contains('weightKg'));
    });
    test('yaş 14–100 dışı reddedilir', () {
      expect(
          profile(birthYear: 2020).validate(now: now), contains('birthYear'));
      expect(
          profile(birthYear: 1900).validate(now: now), contains('birthYear'));
    });
    test('NaN / sonsuz reddedilir', () {
      expect(
          profile(height: double.nan).validate(now: now), contains('heightCm'));
      expect(profile(weight: double.infinity).validate(now: now),
          contains('weightKg'));
    });
    test('makro toplamı 100 değilse reddedilir', () {
      expect(
          profile(
                  split: const MacroSplit(
                      carbsPct: 50, proteinPct: 20, fatPct: 20))
              .validate(now: now),
          contains('macroSplit'));
    });
    test('plan geçersiz profilde ValidationException fırlatır', () {
      expect(() => CalorieCalculator.plan(profile(height: 50), now: now),
          throwsA(isA<ValidationException>()));
    });
  });

  test('profil JSON gidiş-dönüş', () {
    final p = profile(
        sex: Sex.male,
        activity: ActivityLevel.active,
        goal: Goal.gain,
        split: const MacroSplit(carbsPct: 40, proteinPct: 30, fatPct: 30));
    final back = UserProfile.fromJson(p.toJson());
    expect(back.toJson(), p.toJson());
    expect(back.macroSplit, p.macroSplit);
  });

  test('DaySummary kalan kcal', () {
    final plan = CalorieCalculator.plan(profile(), now: now);
    final s = DaySummary(
        date: now,
        consumed: const Nutrition(kcal: 500),
        byMeal: const {},
        plan: plan);
    expect(s.remainingKcal, plan.targetKcal - 500);
    expect(
        DaySummary(date: now, consumed: Nutrition.zero, byMeal: const {})
            .remainingKcal,
        isNull);
  });
}
