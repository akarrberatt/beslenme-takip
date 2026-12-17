import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'validation.dart';

/// Öğün kaydı. [amount] x [unit]: birim gram ise [amount] gramdır; adet/porsiyon
/// ise [amount], [servingName] adlı porsiyondan kaç tane yenildiğidir
/// (ör. 2 x "1 dilim"). [servingName] boşsa o birimin ilk porsiyonu kullanılır.
@immutable
class MealEntry {
  const MealEntry({
    required this.id,
    required this.date,
    required this.mealType,
    required this.foodId,
    required this.amount,
    required this.unit,
    this.servingName,
  });

  final String id;

  /// Yalnız tarih (yerel gün).
  final DateTime date;
  final MealType mealType;
  final String foodId;
  final double amount;
  final FoodUnit unit;
  final String? servingName;

  Map<String, String> validate() {
    final e = <String, String>{};
    if (!amount.isFinite || amount <= 0) e['amount'] = 'Miktar 0\'dan büyük olmalı';
    if (amount > 10000) e['amount'] = 'Miktar çok büyük';
    if (foodId.isEmpty) e['foodId'] = 'Besin seçilmeli';
    return e;
  }

  MealEntry copyWith({
    DateTime? date,
    MealType? mealType,
    String? foodId,
    double? amount,
    FoodUnit? unit,
    String? servingName,
  }) =>
      MealEntry(
        id: id,
        date: date ?? this.date,
        mealType: mealType ?? this.mealType,
        foodId: foodId ?? this.foodId,
        amount: amount ?? this.amount,
        unit: unit ?? this.unit,
        servingName: servingName ?? this.servingName,
      );

  factory MealEntry.fromJson(Map<String, dynamic> json) => MealEntry(
        id: readString(json, 'id'),
        date: parseDayKey(json['date']),
        mealType: enumByName(MealType.values, json['mealType'], 'mealType'),
        foodId: readString(json, 'foodId'),
        amount: readDouble(json, 'amount'),
        unit: FoodUnit.fromJson(json['unit']),
        servingName: json['servingName'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': dayKey(date),
        'mealType': mealType.name,
        'foodId': foodId,
        'amount': amount,
        'unit': unit.json,
        if (servingName != null) 'servingName': servingName,
      };

  @override
  bool operator ==(Object other) =>
      other is MealEntry &&
      other.id == id &&
      other.date == date &&
      other.mealType == mealType &&
      other.foodId == foodId &&
      other.amount == amount &&
      other.unit == unit &&
      other.servingName == servingName;

  @override
  int get hashCode =>
      Object.hash(id, date, mealType, foodId, amount, unit, servingName);
}

/// Su kaydı (ml). Bir günde birden çok kayıt olabilir.
@immutable
class WaterLog {
  const WaterLog({required this.id, required this.date, required this.ml});

  static const maxMl = 5000;

  /// Bir günün toplam su üst sınırı (ml).
  static const maxDayMl = 10000;

  final String id;
  final DateTime date;
  final int ml;

  Map<String, String> validate() => (ml <= 0 || ml > maxMl)
      ? {'ml': 'Su miktarı 1-$maxMl ml arasında olmalı'}
      : const {};

  factory WaterLog.fromJson(Map<String, dynamic> json) => WaterLog(
        id: readString(json, 'id'),
        date: parseDayKey(json['date']),
        ml: (json['ml'] as num).toInt(),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'date': dayKey(date), 'ml': ml};

  @override
  bool operator ==(Object other) =>
      other is WaterLog &&
      other.id == id &&
      other.date == date &&
      other.ml == ml;

  @override
  int get hashCode => Object.hash(id, date, ml);
}

/// Kilo kaydı. Günde tek kayıt tutulur (aynı güne yazmak üzerine yazar).
@immutable
class WeightLog {
  const WeightLog({required this.date, required this.kg});

  final DateTime date;
  final double kg;

  Map<String, String> validate() => (!kg.isFinite || kg < 30 || kg > 300)
      ? {'kg': 'Kilo 30-300 kg arasında olmalı'}
      : const {};

  factory WeightLog.fromJson(Map<String, dynamic> json) => WeightLog(
        date: parseDayKey(json['date']),
        kg: readDouble(json, 'kg'),
      );

  Map<String, dynamic> toJson() => {'date': dayKey(date), 'kg': kg};

  @override
  bool operator ==(Object other) =>
      other is WeightLog && other.date == date && other.kg == kg;

  @override
  int get hashCode => Object.hash(date, kg);
}
