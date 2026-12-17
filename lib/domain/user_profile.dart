import 'package:flutter/foundation.dart';

import 'calorie_calculator.dart';
import 'enums.dart';
import 'validation.dart';

/// Makro bölüşümü, yüzde olarak (toplam 100). Varsayılan %50 karb / %20 protein / %30 yağ.
@immutable
class MacroSplit {
  const MacroSplit({
    this.carbsPct = 50,
    this.proteinPct = 20,
    this.fatPct = 30,
  });

  static const standard = MacroSplit();

  final int carbsPct;
  final int proteinPct;
  final int fatPct;

  bool get isValid =>
      carbsPct >= 0 &&
      proteinPct >= 0 &&
      fatPct >= 0 &&
      carbsPct + proteinPct + fatPct == 100;

  /// Elle ayarda her makro için yüzde sınırları.
  static const minPct = 10;
  static const maxPct = 80;

  /// Elle ayarda yüzde adımı.
  static const stepPct = 5;

  /// [macro] yüzdesini [pct]'ye çeker (sınırlara ve 5'lik adıma oturtur); toplam
  /// her zaman 100 kalır: fark diğer iki makroya mevcut oranlarıyla bölüştürülür.
  MacroSplit withPct(Macro macro, int pct) {
    int round5(num v) => (v / stepPct).round() * stepPct;
    final v = round5(pct).clamp(minPct, maxPct);
    final rest = 100 - v;
    final others = switch (macro) {
      Macro.protein => [carbsPct, fatPct],
      Macro.carbs => [proteinPct, fatPct],
      Macro.fat => [proteinPct, carbsPct],
    };
    final sum = others[0] + others[1];
    var a = sum == 0 ? round5(rest / 2) : round5(rest * others[0] / sum);
    a = a.clamp(minPct, rest - minPct);
    final b = rest - a;
    return switch (macro) {
      Macro.protein => MacroSplit(proteinPct: v, carbsPct: a, fatPct: b),
      Macro.carbs => MacroSplit(carbsPct: v, proteinPct: a, fatPct: b),
      Macro.fat => MacroSplit(fatPct: v, proteinPct: a, carbsPct: b),
    };
  }

  factory MacroSplit.fromJson(Map<String, dynamic> json) => MacroSplit(
        carbsPct: (json['carbsPct'] as num).toInt(),
        proteinPct: (json['proteinPct'] as num).toInt(),
        fatPct: (json['fatPct'] as num).toInt(),
      );

  Map<String, dynamic> toJson() =>
      {'carbsPct': carbsPct, 'proteinPct': proteinPct, 'fatPct': fatPct};

  @override
  bool operator ==(Object other) =>
      other is MacroSplit &&
      other.carbsPct == carbsPct &&
      other.proteinPct == proteinPct &&
      other.fatPct == fatPct;

  @override
  int get hashCode => Object.hash(carbsPct, proteinPct, fatPct);
}

/// Makro türü (elle hedef ayarında hangi yüzdenin değiştiği).
enum Macro { protein, carbs, fat }

/// Kullanıcının elle belirlediği günlük hedef (kalori + makro yüzdeleri).
/// Doluysa otomatik hesabın yerine geçer; null'a dönmek "Otomatiğe dön"dür.
@immutable
class ManualGoal {
  const ManualGoal({required this.kcal, this.split = MacroSplit.standard});

  /// Elle ayarda kalori adımı (kcal).
  static const stepKcal = 50;

  /// Üst sınır (kcal/gün).
  static const maxKcal = 6000;

  final int kcal;
  final MacroSplit split;

  ManualGoal copyWith({int? kcal, MacroSplit? split}) =>
      ManualGoal(kcal: kcal ?? this.kcal, split: split ?? this.split);

  factory ManualGoal.fromJson(Map<String, dynamic> json) => ManualGoal(
        kcal: (json['kcal'] as num).toInt(),
        split: MacroSplit.fromJson(
            Map<String, dynamic>.from(json['split'] as Map)),
      );

  Map<String, dynamic> toJson() => {'kcal': kcal, 'split': split.toJson()};

  @override
  bool operator ==(Object other) =>
      other is ManualGoal && other.kcal == kcal && other.split == split;

  @override
  int get hashCode => Object.hash(kcal, split);
}

/// Kullanıcı profili (tek kayıt). Doğum yılı ile saklanır; yaş hesaplanır.
@immutable
class UserProfile {
  const UserProfile({
    required this.sex,
    required this.birthYear,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
    this.macroSplit = MacroSplit.standard,
    this.manualGoal,
  });

  final Sex sex;
  final int birthYear;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activity;
  final Goal goal;
  final MacroSplit macroSplit;

  /// Elle ayarlanmış hedef; null ise hedef profilden otomatik hesaplanır.
  final ManualGoal? manualGoal;

  // Makul aralıklar (aralık dışı reddedilir).
  static const minAge = 14;
  static const maxAge = 100;
  static const minHeightCm = 100.0;
  static const maxHeightCm = 250.0;
  static const minWeightKg = 30.0;
  static const maxWeightKg = 300.0;

  int ageAt(DateTime now) => now.year - birthYear;

  /// Boş map = geçerli. Anahtarlar: birthYear, heightCm, weightKg, macroSplit.
  Map<String, String> validate({DateTime? now}) {
    final e = <String, String>{};
    final age = ageAt(now ?? DateTime.now());
    if (age < minAge || age > maxAge) {
      e['birthYear'] = 'Yaş $minAge-$maxAge arasında olmalı';
    }
    if (!heightCm.isFinite ||
        heightCm < minHeightCm ||
        heightCm > maxHeightCm) {
      e['heightCm'] =
          'Boy ${minHeightCm.toInt()}-${maxHeightCm.toInt()} cm arasında olmalı';
    }
    if (!weightKg.isFinite ||
        weightKg < minWeightKg ||
        weightKg > maxWeightKg) {
      e['weightKg'] =
          'Kilo ${minWeightKg.toInt()}-${maxWeightKg.toInt()} kg arasında olmalı';
    }
    if (!macroSplit.isValid) {
      e['macroSplit'] = 'Makro yüzdeleri 0 veya üzeri olup toplamı 100 olmalı';
    }
    final m = manualGoal;
    if (m != null) {
      final floor = CalorieCalculator.floorFor(sex);
      if (m.kcal < floor || m.kcal > ManualGoal.maxKcal) {
        e['manualKcal'] =
            'Elle hedef $floor-${ManualGoal.maxKcal} kcal arasında olmalı';
      }
      if (!m.split.isValid) {
        e['manualSplit'] = 'Makro yüzdelerinin toplamı 100 olmalı';
      }
    }
    return e;
  }

  void ensureValid({DateTime? now}) {
    final e = validate(now: now);
    if (e.isNotEmpty) throw ValidationException(e);
  }

  UserProfile copyWith({
    Sex? sex,
    int? birthYear,
    double? heightCm,
    double? weightKg,
    ActivityLevel? activity,
    Goal? goal,
    MacroSplit? macroSplit,
    ManualGoal? manualGoal,
    bool clearManualGoal = false,
  }) =>
      UserProfile(
        sex: sex ?? this.sex,
        birthYear: birthYear ?? this.birthYear,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        activity: activity ?? this.activity,
        goal: goal ?? this.goal,
        macroSplit: macroSplit ?? this.macroSplit,
        manualGoal: clearManualGoal ? null : (manualGoal ?? this.manualGoal),
      );

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        sex: enumByName(Sex.values, json['sex'], 'sex'),
        birthYear: (json['birthYear'] as num).toInt(),
        heightCm: readDouble(json, 'heightCm'),
        weightKg: readDouble(json, 'weightKg'),
        activity:
            enumByName(ActivityLevel.values, json['activity'], 'activity'),
        goal: enumByName(Goal.values, json['goal'], 'goal'),
        macroSplit: json['macroSplit'] == null
            ? MacroSplit.standard
            : MacroSplit.fromJson(
                Map<String, dynamic>.from(json['macroSplit'] as Map)),
        manualGoal: json['manualGoal'] == null
            ? null
            : ManualGoal.fromJson(
                Map<String, dynamic>.from(json['manualGoal'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'sex': sex.name,
        'birthYear': birthYear,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'activity': activity.name,
        'goal': goal.name,
        'macroSplit': macroSplit.toJson(),
        if (manualGoal != null) 'manualGoal': manualGoal!.toJson(),
      };

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.sex == sex &&
      other.birthYear == birthYear &&
      other.heightCm == heightCm &&
      other.weightKg == weightKg &&
      other.activity == activity &&
      other.goal == goal &&
      other.macroSplit == macroSplit &&
      other.manualGoal == manualGoal;

  @override
  int get hashCode => Object.hash(sex, birthYear, heightCm, weightKg, activity,
      goal, macroSplit, manualGoal);
}
