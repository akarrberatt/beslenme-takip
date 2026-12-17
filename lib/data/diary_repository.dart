import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';
import 'app_storage.dart';

/// Günlük öğün kayıtları. Anahtar `yyyy-MM-dd|<id>` olduğundan bir günün
/// kayıtları, diğer günler çözümlenmeden bulunur.
class DiaryRepository {
  DiaryRepository(this._box, this._lookupFood);

  final Box<String> _box;

  /// Besin id -> [Food] (genelde `FoodRepository.byId`).
  final Food? Function(String id) _lookupFood;

  static String _key(DateTime date, String id) => '${dayKey(date)}|$id';

  MealEntry _decode(String raw) =>
      MealEntry.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  /// Bir günün kayıtları, ekleme sırasıyla (id zaman sıralıdır).
  List<MealEntry> entriesForDay(DateTime day) {
    final prefix = '${dayKey(day)}|';
    final keys = _box.keys
        .cast<String>()
        .where((k) => k.startsWith(prefix))
        .toList()
      ..sort();
    return [for (final k in keys) _decode(_box.get(k)!)];
  }

  /// Yeni kayıt ekler (kimlik atanır). Geçersizse [ValidationException].
  Future<MealEntry> add({
    required DateTime date,
    required MealType mealType,
    required String foodId,
    required double amount,
    required FoodUnit unit,
    String? servingName,
  }) async {
    final entry = MealEntry(
      id: newId(),
      date: dateOnly(date),
      mealType: mealType,
      foodId: foodId,
      amount: amount,
      unit: unit,
      servingName: servingName,
    );
    await _write(entry);
    return entry;
  }

  /// Var olan kaydı (aynı id) günceller; gün değiştiyse taşır.
  Future<void> update(MealEntry entry) async {
    final suffix = '|${entry.id}';
    final old = _box.keys.cast<String>().where((k) => k.endsWith(suffix));
    for (final k in old.toList()) {
      await _box.delete(k);
    }
    await _write(entry);
  }

  Future<void> _write(MealEntry entry) async {
    final e = entry.validate();
    if (e.isNotEmpty) throw ValidationException(e);
    final normalized = entry.copyWith(date: dateOnly(entry.date));
    await _box.put(
        _key(normalized.date, normalized.id), jsonEncode(normalized.toJson()));
  }

  Future<void> delete(MealEntry entry) => _box.delete(_key(entry.date, entry.id));

  /// Tek kaydın besin değeri (besin bulunamazsa sıfır).
  Nutrition nutritionOf(MealEntry entry) {
    final food = _lookupFood(entry.foodId);
    if (food == null) return Nutrition.zero;
    return food.nutritionFor(entry.amount, entry.unit,
        servingName: entry.servingName);
  }

  /// Günün toplamı.
  Nutrition totalsForDay(DateTime day) => entriesForDay(day)
      .fold(Nutrition.zero, (sum, e) => sum + nutritionOf(e));

  /// Günün öğün bazında toplamı (kaydı olmayan öğün haritada yer almaz).
  Map<MealType, Nutrition> totalsByMeal(DateTime day) {
    final map = <MealType, Nutrition>{};
    for (final e in entriesForDay(day)) {
      map[e.mealType] = (map[e.mealType] ?? Nutrition.zero) + nutritionOf(e);
    }
    return map;
  }

  /// [from]..[to] (dahil) günlük toplamlar; kaydı olmayan günler 0 ile gelir.
  Map<DateTime, Nutrition> totalsForRange(DateTime from, DateTime to) {
    final map = <DateTime, Nutrition>{};
    for (var d = dateOnly(from);
        !d.isAfter(dateOnly(to));
        d = DateTime(d.year, d.month, d.day + 1)) {
      map[d] = totalsForDay(d);
    }
    return map;
  }

  /// Tüm kayıtlar (dışa aktarma için).
  List<MealEntry> all() {
    final keys = _box.keys.cast<String>().toList()..sort();
    return [for (final k in keys) _decode(_box.get(k)!)];
  }

  /// İçe aktarma: tüm kayıtları [entries] ile değiştirir.
  Future<void> replaceAll(List<MealEntry> entries) async {
    await _box.clear();
    for (final e in entries) {
      await _write(e);
    }
  }
}
