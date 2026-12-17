import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';

/// Kilo kayıtları. Günde tek kayıt: aynı güne yazmak üzerine yazar.
class WeightRepository {
  WeightRepository(this._box);

  final Box<String> _box;

  WeightLog _decode(String raw) =>
      WeightLog.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  /// Tarihe göre artan sırada tüm kayıtlar.
  List<WeightLog> all() {
    final keys = _box.keys.cast<String>().toList()..sort();
    return [for (final k in keys) _decode(_box.get(k)!)];
  }

  WeightLog? latest() {
    final list = all();
    return list.isEmpty ? null : list.last;
  }

  WeightLog? forDay(DateTime day) {
    final raw = _box.get(dayKey(day));
    return raw == null ? null : _decode(raw);
  }

  /// Geçersiz kiloda [ValidationException].
  Future<void> put(DateTime day, double kg) async {
    final log = WeightLog(date: dateOnly(day), kg: kg);
    final e = log.validate();
    if (e.isNotEmpty) throw ValidationException(e);
    await _box.put(dayKey(log.date), jsonEncode(log.toJson()));
  }

  Future<void> delete(DateTime day) => _box.delete(dayKey(day));

  /// İçe aktarma: tüm kayıtları [logs] ile değiştirir.
  Future<void> replaceAll(List<WeightLog> logs) async {
    await _box.clear();
    for (final l in logs) {
      await _box.put(dayKey(l.date), jsonEncode(l.toJson()));
    }
  }
}
