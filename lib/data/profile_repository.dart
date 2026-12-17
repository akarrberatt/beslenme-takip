import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';
import 'app_storage.dart';

/// Kullanıcı profili (tek kayıt).
class ProfileRepository {
  ProfileRepository(this._box);

  final Box<String> _box;

  /// Kayıtlı profil; yoksa ya da bozuksa null.
  UserProfile? load() {
    final raw = _box.get(AppStorage.profileKey);
    if (raw == null) return null;
    try {
      return UserProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } on Object {
      return null;
    }
  }

  /// Geçersiz profilde [ValidationException] fırlatır, kaydetmez.
  Future<void> save(UserProfile profile, {DateTime? now}) async {
    profile.ensureValid(now: now);
    await _box.put(AppStorage.profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> clear() => _box.delete(AppStorage.profileKey);

  /// İçe aktarma: doğrulamadan yazar (null = profili sil).
  Future<void> restore(UserProfile? profile) async {
    if (profile == null) {
      await clear();
    } else {
      await _box.put(AppStorage.profileKey, jsonEncode(profile.toJson()));
    }
  }
}
