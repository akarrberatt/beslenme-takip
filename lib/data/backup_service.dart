import 'dart:convert';

import '../domain/domain.dart';
import 'diary_repository.dart';
import 'food_repository.dart';
import 'profile_repository.dart';
import 'water_repository.dart';
import 'weight_repository.dart';

/// Tüm kullanıcı verisini JSON'a dışa aktarma, geri yükleme ve sıfırlama.
/// Paket içi besin veritabanı dışa aktarılmaz (yalnız kullanıcının özel besinleri).
class BackupService {
  BackupService({
    required this.profiles,
    required this.foods,
    required this.diary,
    required this.water,
    required this.weights,
  });

  static const formatVersion = 1;

  final ProfileRepository profiles;
  final FoodRepository foods;
  final DiaryRepository diary;
  final WaterRepository water;
  final WeightRepository weights;

  Map<String, dynamic> exportMap({DateTime? now}) => {
        'surum': formatVersion,
        'olusturma': (now ?? DateTime.now()).toUtc().toIso8601String(),
        'profil': profiles.load()?.toJson(),
        'ozelBesinler': [for (final f in foods.customFoods) f.toJson()],
        'gunluk': [for (final e in diary.all()) e.toJson()],
        'su': [for (final l in water.all()) l.toJson()],
        'kilo': [for (final l in weights.all()) l.toJson()],
      };

  /// Girintili JSON metni (kullanıcıya dosya olarak sunulur).
  String exportJson({DateTime? now}) =>
      const JsonEncoder.withIndent('  ').convert(exportMap(now: now));

  /// Verinin TAMAMINI [json] ile değiştirir. Önce hepsi çözümlenir; dosya
  /// bozuksa [FormatException] fırlar ve mevcut veriye DOKUNULMAZ.
  Future<void> importJson(String json) async {
    final Object? raw;
    try {
      raw = jsonDecode(json);
    } on FormatException {
      throw const FormatException('Yedek dosyası geçerli bir JSON değil');
    }
    if (raw is! Map || raw['surum'] != formatVersion) {
      throw const FormatException('Desteklenmeyen yedek sürümü');
    }
    final decoded = Map<String, dynamic>.from(raw);
    Map<String, dynamic> m(Object? o) => Map<String, dynamic>.from(o as Map);
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        [for (final o in (decoded[key] as List? ?? const [])) f(m(o))];

    final profile =
        decoded['profil'] == null ? null : UserProfile.fromJson(m(decoded['profil']));
    final custom = list('ozelBesinler', Food.fromJson);
    final entries = list('gunluk', MealEntry.fromJson);
    final waterLogs = list('su', WaterLog.fromJson);
    final weightLogs = list('kilo', WeightLog.fromJson);
    for (final f in custom) {
      final e = f.validate();
      if (e.isNotEmpty) throw FormatException('Geçersiz besin: ${f.id}');
    }

    // Yazmaya başlamadan önce her şeyi doğrula: yarım içe aktarma olmasın.
    if (profile != null) profile.ensureValid();
    for (final e in entries) {
      if (e.validate().isNotEmpty) throw FormatException('Geçersiz öğün kaydı: ${e.id}');
    }
    for (final l in waterLogs) {
      if (l.validate().isNotEmpty) throw FormatException('Geçersiz su kaydı: ${l.id}');
    }
    for (final l in weightLogs) {
      if (l.validate().isNotEmpty) throw const FormatException('Geçersiz kilo kaydı');
    }

    await profiles.restore(profile);
    await foods.replaceCustom([
      for (final f in custom)
        Food(
          id: f.id,
          name: f.name,
          kcal: f.kcal,
          protein: f.protein,
          carbs: f.carbs,
          fat: f.fat,
          servings: f.servings,
          source: 'kullanıcı tanımlı',
          category: 'ozel',
          isCustom: true,
        ),
    ]);
    await diary.replaceAll(entries);
    await water.replaceAll(waterLogs);
    await weights.replaceAll(weightLogs);
  }

  /// Tüm kullanıcı verisini siler (profil, günlük, su, kilo, özel besinler).
  Future<void> resetAll() async {
    await profiles.clear();
    await foods.replaceCustom(const []);
    await diary.replaceAll(const []);
    await water.replaceAll(const []);
    await weights.replaceAll(const []);
  }
}
