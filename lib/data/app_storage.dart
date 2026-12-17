import 'dart:math';

import 'package:hive_ce_flutter/hive_flutter.dart';

/// Yerel saklama kutuları. Her kutu `Box<String>`: değer = JSON metni.
/// Hive hem Android'de (dosya) hem web'de (IndexedDB) çalışır; ağ kullanılmaz.
class AppStorage {
  AppStorage._({
    required this.profile,
    required this.customFoods,
    required this.diary,
    required this.water,
    required this.weight,
    required this.settings,
  });

  /// Tek kayıt: anahtar [profileKey].
  final Box<String> profile;

  /// Anahtar: besin id.
  final Box<String> customFoods;

  /// Anahtar: `yyyy-MM-dd|<kayıt id>`.
  final Box<String> diary;

  /// Anahtar: `yyyy-MM-dd|<kayıt id>`.
  final Box<String> water;

  /// Anahtar: `yyyy-MM-dd` (günde tek kayıt).
  final Box<String> weight;

  /// Uygulama ayarları (su hedefi, tema). Anahtar: ayar adı.
  final Box<String> settings;

  static const profileKey = 'profile';

  /// Kutuları açar. [path] verilirse (testler) o klasör kullanılır; yoksa
  /// platforma uygun konum ([Hive.initFlutter]) kullanılır.
  static Future<AppStorage> open({String? path}) async {
    if (path != null) {
      Hive.init(path);
    } else {
      await Hive.initFlutter();
    }
    return AppStorage._(
      profile: await Hive.openBox<String>('profile'),
      customFoods: await Hive.openBox<String>('custom_foods'),
      diary: await Hive.openBox<String>('diary'),
      water: await Hive.openBox<String>('water'),
      weight: await Hive.openBox<String>('weight'),
      settings: await Hive.openBox<String>('settings'),
    );
  }

  List<Box<String>> get _all => [profile, customFoods, diary, water, weight, settings];

  /// Tüm kutulardaki veriyi siler (kutular açık kalır).
  Future<void> clearAll() async {
    for (final b in _all) {
      await b.clear();
    }
  }

  Future<void> close() async {
    for (final b in _all) {
      await b.close();
    }
  }
}

final _rng = Random();
int _seq = 0;

/// Çakışmasız, sıralanabilir kayıt kimliği (zaman + sayaç + rastgele).
String newId([String prefix = '']) {
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final s = (_seq++ % 1296).toRadixString(36).padLeft(2, '0');
  final r = _rng.nextInt(46656).toRadixString(36).padLeft(3, '0');
  return '$prefix$t$s$r';
}
