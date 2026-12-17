import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'nutrition.dart';
import 'user_profile.dart';
import 'validation.dart';

/// Günlük makro hedefi (gram).
@immutable
class MacroTargets {
  const MacroTargets(
      {required this.proteinG, required this.carbsG, required this.fatG});

  final double proteinG;
  final double carbsG;
  final double fatG;

  @override
  bool operator ==(Object other) =>
      other is MacroTargets &&
      other.proteinG == proteinG &&
      other.carbsG == carbsG &&
      other.fatG == fatG;

  @override
  int get hashCode => Object.hash(proteinG, carbsG, fatG);
}

/// Hesaplanan günlük plan.
@immutable
class DailyPlan {
  const DailyPlan({
    required this.bmr,
    required this.tdee,
    required this.targetKcal,
    required this.floorApplied,
    required this.macros,
    this.isManual = false,
  });

  /// Bazal metabolizma hızı (kcal/gün), Mifflin-St Jeor.
  final double bmr;

  /// Günlük toplam enerji harcaması = BMR x aktivite katsayısı.
  final double tdee;

  /// Hedefe göre ayarlanmış, alt sınıra çekilmiş günlük kalori hedefi (tam sayı).
  final int targetKcal;

  /// Hedef alt sınırın altına düştüğü için yükseltildiyse true (arayüz uyarı gösterebilir).
  final bool floorApplied;
  final MacroTargets macros;

  /// Hedef kullanıcı tarafından elle ayarlandıysa true.
  final bool isManual;

  @override
  bool operator ==(Object other) =>
      other is DailyPlan &&
      other.isManual == isManual &&
      other.bmr == bmr &&
      other.tdee == tdee &&
      other.targetKcal == targetKcal &&
      other.floorApplied == floorApplied &&
      other.macros == macros;

  @override
  int get hashCode => Object.hash(bmr, tdee, targetKcal, floorApplied, macros, isManual);
}

/// Saf (durumsuz) kalori / makro hesapları.
class CalorieCalculator {
  const CalorieCalculator._();

  /// Güvenlik alt sınırları (kcal/gün).
  static const femaleFloorKcal = 1200;
  static const maleFloorKcal = 1500;

  /// Mifflin-St Jeor: 10*kg + 6.25*cm - 5*yaş + (erkek +5 / kadın -161).
  static double bmr({
    required Sex sex,
    required double weightKg,
    required double heightCm,
    required int age,
  }) =>
      10 * weightKg +
      6.25 * heightCm -
      5 * age +
      (sex == Sex.male ? 5 : -161);

  static double tdee(double bmr, ActivityLevel activity) =>
      bmr * activity.factor;

  static int floorFor(Sex sex) =>
      sex == Sex.male ? maleFloorKcal : femaleFloorKcal;

  /// Makro gramları: protein/karb 4 kcal/g, yağ 9 kcal/g.
  static MacroTargets macroTargets(int kcal, MacroSplit split) => MacroTargets(
        proteinG: kcal * split.proteinPct / 100 / 4,
        carbsG: kcal * split.carbsPct / 100 / 4,
        fatG: kcal * split.fatPct / 100 / 9,
      );

  /// Profil geçersizse [ValidationException] fırlatır. Profilde elle hedef
  /// varsa o kullanılır (bmr/tdee yine hesaplanır, [DailyPlan.isManual] true).
  static DailyPlan plan(UserProfile profile, {DateTime? now}) {
    final at = now ?? DateTime.now();
    profile.ensureValid(now: at);
    final b = bmr(
      sex: profile.sex,
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
      age: profile.ageAt(at),
    );
    final t = tdee(b, profile.activity);
    final manual = profile.manualGoal;
    if (manual != null) {
      return DailyPlan(
        bmr: b,
        tdee: t,
        targetKcal: manual.kcal,
        floorApplied: false,
        macros: macroTargets(manual.kcal, manual.split),
        isManual: true,
      );
    }
    final raw = (t + profile.goal.deltaKcal).round();
    final floor = floorFor(profile.sex);
    final target = raw < floor ? floor : raw;
    return DailyPlan(
      bmr: b,
      tdee: t,
      targetKcal: target,
      floorApplied: raw < floor,
      macros: macroTargets(target, profile.macroSplit),
    );
  }
}

/// Bir günün özeti: alınan toplam, öğün kırılımı, varsa hedef.
@immutable
class DaySummary {
  const DaySummary({
    required this.date,
    required this.consumed,
    required this.byMeal,
    this.plan,
  });

  final DateTime date;
  final Nutrition consumed;
  final Map<MealType, Nutrition> byMeal;
  final DailyPlan? plan;

  /// Kalan kcal (hedef yoksa null; aşıldıysa negatif).
  double? get remainingKcal =>
      plan == null ? null : plan!.targetKcal - consumed.kcal;
}
