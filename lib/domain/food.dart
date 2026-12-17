import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'nutrition.dart';
import 'validation.dart';

/// Bir besinin porsiyon ölçüsü. Örn. `adet / "1 dilim" / 28 g`.
/// [unit] yalnız [FoodUnit.piece] veya [FoodUnit.portion] olur (gram her besinde vardır).
@immutable
class Serving {
  const Serving({required this.unit, required this.name, required this.grams});

  final FoodUnit unit;
  final String name;
  final double grams;

  factory Serving.fromJson(Map<String, dynamic> json) {
    final unit = FoodUnit.fromJson(json['birim']);
    if (unit == FoodUnit.gram) {
      throw const FormatException('Porsiyon birimi gram olamaz');
    }
    final grams = readDouble(json, 'gram');
    if (grams <= 0) throw const FormatException('Porsiyon gramı > 0 olmalı');
    return Serving(unit: unit, name: readString(json, 'ad'), grams: grams);
  }

  Map<String, dynamic> toJson() =>
      {'birim': unit.json, 'ad': name, 'gram': grams};

  @override
  bool operator ==(Object other) =>
      other is Serving &&
      other.unit == unit &&
      other.name == name &&
      other.grams == grams;

  @override
  int get hashCode => Object.hash(unit, name, grams);
}

/// Besin. Tüm değerler 100 g başınadır.
@immutable
class Food {
  const Food({
    required this.id,
    required this.name,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.servings = const [],
    this.source = '',
    this.category = '',
    this.isCustom = false,
  });

  /// Kullanıcının kendi eklediği besin ([isCustom] true, kaynak "kullanıcı tanımlı").
  factory Food.custom({
    required String id,
    required String name,
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    List<Serving> servings = const [],
  }) =>
      Food(
        id: id,
        name: name,
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        servings: servings,
        source: 'kullanıcı tanımlı',
        category: 'ozel',
        isCustom: true,
      );

  /// Özel besin adı üst sınırı (karakter).
  static const maxNameLength = 60;

  final String id;
  final String name;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final List<Serving> servings;

  /// Değerin kaynağı (ör. "USDA FDC 174924 ..." ya da "hesaplanmış: ...").
  final String source;
  final String category;
  final bool isCustom;

  /// 100 g başına besin değeri.
  Nutrition get per100g =>
      Nutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat);

  /// Bu besin için seçilebilir birimler (gram her zaman vardır).
  List<FoodUnit> get units => [
        FoodUnit.gram,
        for (final u in const [FoodUnit.piece, FoodUnit.portion])
          if (servings.any((s) => s.unit == u)) u,
      ];

  /// [unit] için ilk porsiyon; yoksa null. [name] verilirse o adlı porsiyon.
  Serving? servingFor(FoodUnit unit, {String? name}) {
    if (unit == FoodUnit.gram) return null;
    if (name != null) {
      for (final s in servings) {
        if (s.unit == unit && s.name == name) return s;
      }
    }
    for (final s in servings) {
      if (s.unit == unit) return s;
    }
    return null;
  }

  /// [amount] x [unit] kaç gram eder? Çözülemezse (örn. porsiyonu olmayan besinde
  /// "adet") null döner. Birimi gram olan miktar doğrudan gramdır.
  double? gramsFor(double amount, FoodUnit unit, {String? servingName}) {
    if (unit == FoodUnit.gram) return amount;
    final s = servingFor(unit, name: servingName);
    return s == null ? null : amount * s.grams;
  }

  /// Bu miktarın toplam besin değeri; gram çözülemezse [Nutrition.zero].
  Nutrition nutritionFor(double amount, FoodUnit unit, {String? servingName}) {
    final g = gramsFor(amount, unit, servingName: servingName);
    if (g == null) return Nutrition.zero;
    return per100g.scaled(g / 100);
  }

  /// Hata yoksa boş map. Anahtar: alan adı.
  Map<String, String> validate() {
    final e = <String, String>{};
    if (id.trim().isEmpty) e['id'] = 'Kimlik boş olamaz';
    if (name.trim().isEmpty) e['name'] = 'Besin adı boş olamaz';
    if (isCustom && name.trim().length > maxNameLength) {
      e['name'] = 'Besin adı en fazla $maxNameLength karakter olabilir';
    }
    for (final entry in {
      'kcal': kcal,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    }.entries) {
      if (!entry.value.isFinite || entry.value < 0) {
        e[entry.key] = 'Değer negatif olamaz';
      }
    }
    if (kcal > 900) e['kcal'] = '100 g için en fazla 900 kcal olabilir';
    if (protein + carbs + fat > 100.5) {
      e['macros'] = '100 g içinde makroların toplamı 100 g\'ı geçemez';
    }
    for (final s in servings) {
      if (!s.grams.isFinite || s.grams <= 0) {
        e['servings'] = 'Porsiyon gramı > 0 olmalı';
      }
    }
    return e;
  }

  factory Food.fromJson(Map<String, dynamic> json) {
    final servings = <Serving>[
      for (final s in (json['porsiyonlar'] as List? ?? const []))
        Serving.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
    return Food(
      id: readString(json, 'id'),
      name: readString(json, 'ad'),
      kcal: readDouble(json, 'kcal'),
      protein: readDouble(json, 'protein'),
      carbs: readDouble(json, 'karb'),
      fat: readDouble(json, 'yag'),
      servings: servings,
      source: (json['kaynak'] as String?) ?? '',
      category: (json['kategori'] as String?) ?? '',
      isCustom: json['ozel'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ad': name,
        'kategori': category,
        'kcal': kcal,
        'protein': protein,
        'karb': carbs,
        'yag': fat,
        'porsiyonlar': [for (final s in servings) s.toJson()],
        'kaynak': source,
        if (isCustom) 'ozel': true,
      };

  @override
  bool operator ==(Object other) =>
      other is Food &&
      other.id == id &&
      other.name == name &&
      other.kcal == kcal &&
      other.protein == protein &&
      other.carbs == carbs &&
      other.fat == fat &&
      listEquals(other.servings, servings) &&
      other.source == source &&
      other.category == category &&
      other.isCustom == isCustom;

  @override
  int get hashCode => Object.hash(id, name, kcal, protein, carbs, fat,
      Object.hashAll(servings), source, category, isCustom);
}
