import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';
import 'providers.dart';

/// Tema tercihi (arayüzde `ThemeMode` karşılığına çevrilir).
enum AppThemeMode { system, light, dark }

/// Uygulama ayarları: günlük su hedefi (ml) ve tema. Hive `settings` kutusunda.
class SettingsRepository {
  SettingsRepository(this._box);

  final Box<String> _box;

  static const defaultWaterGoalMl = 2000;
  static const minWaterGoalMl = 500;
  static const maxWaterGoalMl = 6000;

  static const _waterKey = 'waterGoalMl';
  static const _themeKey = 'themeMode';

  /// Kayıtlı su hedefi; yoksa ya da bozuksa [defaultWaterGoalMl].
  int get waterGoalMl {
    final v = int.tryParse(_box.get(_waterKey) ?? '');
    if (v == null || v < minWaterGoalMl || v > maxWaterGoalMl) {
      return defaultWaterGoalMl;
    }
    return v;
  }

  /// Aralık dışında [ValidationException] fırlatır.
  Future<void> setWaterGoalMl(int ml) async {
    if (ml < minWaterGoalMl || ml > maxWaterGoalMl) {
      throw ValidationException({
        'waterGoalMl':
            'Su hedefi $minWaterGoalMl-$maxWaterGoalMl ml arasında olmalı'
      });
    }
    await _box.put(_waterKey, '$ml');
  }

  AppThemeMode get themeMode {
    final raw = _box.get(_themeKey);
    for (final m in AppThemeMode.values) {
      if (m.name == raw) return m;
    }
    return AppThemeMode.system;
  }

  Future<void> setThemeMode(AppThemeMode mode) => _box.put(_themeKey, mode.name);
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
    (ref) => SettingsRepository(ref.watch(appStorageProvider).settings));

class WaterGoalNotifier extends Notifier<int> {
  @override
  int build() => ref.watch(settingsRepositoryProvider).waterGoalMl;

  /// [ValidationException] fırlatabilir.
  Future<void> set(int ml) async {
    await ref.read(settingsRepositoryProvider).setWaterGoalMl(ml);
    state = ml;
  }
}

/// Günlük su hedefi (ml); varsayılan 2000.
final waterGoalProvider =
    NotifierProvider<WaterGoalNotifier, int>(WaterGoalNotifier.new);

class ThemeModeNotifier extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() => ref.watch(settingsRepositoryProvider).themeMode;

  Future<void> set(AppThemeMode mode) async {
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    state = mode;
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, AppThemeMode>(ThemeModeNotifier.new);
