import 'dart:io';

import 'package:beslenme_takip/data/app_storage.dart';
import 'package:beslenme_takip/data/backup_service.dart';
import 'package:beslenme_takip/data/diary_repository.dart';
import 'package:beslenme_takip/data/food_repository.dart';
import 'package:beslenme_takip/data/profile_repository.dart';
import 'package:beslenme_takip/data/water_repository.dart';
import 'package:beslenme_takip/data/weight_repository.dart';

/// Gerçek Hive (geçici klasör) + diskten okunan besin JSON'u ile tam depo seti.
class TestEnv {
  TestEnv._(this.dir, this.storage, this.foods);

  final Directory dir;
  final AppStorage storage;
  final FoodRepository foods;

  late final profiles = ProfileRepository(storage.profile);
  late final diary = DiaryRepository(storage.diary, foods.byId);
  late final water = WaterRepository(storage.water);
  late final weights = WeightRepository(storage.weight);
  late final backup = BackupService(
    profiles: profiles,
    foods: foods,
    diary: diary,
    water: water,
    weights: weights,
  );

  static Future<TestEnv> create() async {
    final dir = await Directory.systemTemp.createTemp('beslenme_test_');
    final storage = await AppStorage.open(path: dir.path);
    final foods = FoodRepository(
      storage.customFoods,
      loadAsset: () => File('assets/foods/foods_tr.json').readAsString(),
    );
    await foods.load();
    return TestEnv._(dir, storage, foods);
  }

  Future<void> dispose() async {
    await storage.close();
    await dir.delete(recursive: true);
  }
}
