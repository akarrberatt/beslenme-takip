import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';
import 'app_storage.dart';

/// Su kayıtları (ml). Bir günde birden çok kayıt olabilir.
class WaterRepository {
  WaterRepository(this._box);

  final Box<String> _box;

  static String _key(DateTime date, String id) => '${dayKey(date)}|$id';

  WaterLog _decode(String raw) =>
      WaterLog.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  List<WaterLog> logsForDay(DateTime day) {
    final prefix = '${dayKey(day)}|';
    final keys =
        _box.keys.cast<String>().where((k) => k.startsWith(prefix)).toList()
          ..sort();
    return [for (final k in keys) _decode(_box.get(k)!)];
  }

  int totalMlForDay(DateTime day) =>
      logsForDay(day).fold(0, (sum, l) => sum + l.ml);

  /// Geçersiz miktarda [ValidationException].
  Future<WaterLog> add(DateTime date, int ml) async {
    final log = WaterLog(id: newId(), date: dateOnly(date), ml: ml);
    final e = log.validate();
    if (e.isNotEmpty) throw ValidationException(e);
    if (totalMlForDay(log.date) + ml > WaterLog.maxDayMl) {
      throw ValidationException({
        'ml': 'Günlük su toplamı en fazla ${WaterLog.maxDayMl} ml olabilir'
      });
    }
    await _box.put(_key(log.date, log.id), jsonEncode(log.toJson()));
    return log;
  }

  Future<void> delete(WaterLog log) => _box.delete(_key(log.date, log.id));

  /// Tüm kayıtlar (dışa aktarma için).
  List<WaterLog> all() {
    final keys = _box.keys.cast<String>().toList()..sort();
    return [for (final k in keys) _decode(_box.get(k)!)];
  }

  /// İçe aktarma: tüm kayıtları [logs] ile değiştirir.
  Future<void> replaceAll(List<WaterLog> logs) async {
    await _box.clear();
    for (final l in logs) {
      await _box.put(_key(l.date, l.id), jsonEncode(l.toJson()));
    }
  }
}
