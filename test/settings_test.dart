import 'package:beslenme_takip/data/settings_repository.dart';
import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  test('su hedefi varsayılan 2000, yazılan değer kalıcı', () async {
    final repo = SettingsRepository(env.storage.settings);
    expect(repo.waterGoalMl, 2000);
    await repo.setWaterGoalMl(2500);
    expect(SettingsRepository(env.storage.settings).waterGoalMl, 2500);
  });

  test('su hedefi aralık dışında reddedilir ve eski değer kalır', () async {
    final repo = SettingsRepository(env.storage.settings);
    await repo.setWaterGoalMl(1500);
    await expectLater(repo.setWaterGoalMl(100), throwsA(isA<ValidationException>()));
    await expectLater(repo.setWaterGoalMl(7000), throwsA(isA<ValidationException>()));
    expect(repo.waterGoalMl, 1500);
  });

  test('tema varsayılan sistem; seçim saklanır; bozuk değer sistem sayılır', () async {
    final repo = SettingsRepository(env.storage.settings);
    expect(repo.themeMode, AppThemeMode.system);
    await repo.setThemeMode(AppThemeMode.dark);
    expect(repo.themeMode, AppThemeMode.dark);
    await env.storage.settings.put('themeMode', 'bozuk');
    expect(repo.themeMode, AppThemeMode.system);
  });
}
