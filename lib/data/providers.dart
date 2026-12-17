/// Riverpod provider'ları (Riverpod 3). Arayüz yalnız bu dosyayı kullanır.
///
/// Başlatma: `main()` içinde `await bootstrapOverrides()` sonucunu
/// `ProviderScope(overrides: ...)`'a verin; sonrasında her okuma SENKRONDUR.
///
/// Reaktiflik: yazma işlemleri `*ActionsProvider` üzerinden yapılır; bunlar
/// depoya yazar ve ilgili "revizyon" sayacını artırarak okuyan provider'ları
/// yeniler. Depoyu doğrudan çağırıp yazarsanız arayüz yenilenmez.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';

import '../domain/domain.dart';
import 'app_storage.dart';
import 'backup_service.dart';
import 'diary_repository.dart';
import 'food_repository.dart';
import 'profile_repository.dart';
import 'water_repository.dart';
import 'weight_repository.dart';

export 'app_storage.dart' show AppStorage, newId;
export 'backup_service.dart' show BackupService;
export 'diary_repository.dart' show DiaryRepository;
export 'food_repository.dart' show FoodRepository, foodsAssetPath;
export 'profile_repository.dart' show ProfileRepository;
export 'water_repository.dart' show WaterRepository;
export 'weight_repository.dart' show WeightRepository;

// ---------------------------------------------------------------- başlatma

/// Saklama + yüklenmiş besin deposu + tr_TR tarih verisi hazırlar.
/// `ProviderScope(overrides: await bootstrapOverrides(), ...)` şeklinde kullanın.
/// [storagePath] yalnız testler içindir.
Future<List<Override>> bootstrapOverrides({String? storagePath}) async {
  await initializeDateFormatting('tr_TR');
  final storage = await AppStorage.open(path: storagePath);
  final foods = FoodRepository(storage.customFoods);
  await foods.load();
  return [
    appStorageProvider.overrideWithValue(storage),
    foodRepositoryProvider.overrideWithValue(foods),
  ];
}

final appStorageProvider = Provider<AppStorage>(
  (ref) => throw UnimplementedError('bootstrapOverrides() ile override edin'),
);

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => throw UnimplementedError('bootstrapOverrides() ile override edin'),
);

// ---------------------------------------------------------------- depolar

final profileRepositoryProvider = Provider<ProfileRepository>(
    (ref) => ProfileRepository(ref.watch(appStorageProvider).profile));

final diaryRepositoryProvider = Provider<DiaryRepository>((ref) =>
    DiaryRepository(ref.watch(appStorageProvider).diary,
        ref.watch(foodRepositoryProvider).byId));

final waterRepositoryProvider = Provider<WaterRepository>(
    (ref) => WaterRepository(ref.watch(appStorageProvider).water));

final weightRepositoryProvider = Provider<WeightRepository>(
    (ref) => WeightRepository(ref.watch(appStorageProvider).weight));

final backupServiceProvider = Provider<BackupService>((ref) => BackupService(
      profiles: ref.watch(profileRepositoryProvider),
      foods: ref.watch(foodRepositoryProvider),
      diary: ref.watch(diaryRepositoryProvider),
      water: ref.watch(waterRepositoryProvider),
      weights: ref.watch(weightRepositoryProvider),
    ));

// ---------------------------------------------------------------- revizyon

/// Yazma sonrası artan sayaç; okuyan provider'lar bunu izleyip yenilenir.
class RevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

NotifierProvider<RevisionNotifier, int> _revision() =>
    NotifierProvider<RevisionNotifier, int>(RevisionNotifier.new);

final customFoodsRevisionProvider = _revision();
final diaryRevisionProvider = _revision();
final waterRevisionProvider = _revision();
final weightRevisionProvider = _revision();

// ---------------------------------------------------------------- profil

/// Kayıtlı profil (yoksa null → karşılama/kurulum ekranı gösterin).
class ProfileNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => ref.watch(profileRepositoryProvider).load();

  /// Doğrular ve kaydeder; geçersizse [ValidationException] fırlatır.
  Future<void> save(UserProfile profile) async {
    await ref.read(profileRepositoryProvider).save(profile);
    state = profile;
  }

  /// Elle hedef koyar; [goal] null ise otomatiğe döner. Profil yoksa sessizce
  /// bir şey yapmaz. Geçersizse [ValidationException] fırlatır.
  Future<void> setManualGoal(ManualGoal? goal) async {
    final p = state;
    if (p == null) return;
    await save(goal == null
        ? p.copyWith(clearManualGoal: true)
        : p.copyWith(manualGoal: goal));
  }

  Future<void> clear() async {
    await ref.read(profileRepositoryProvider).clear();
    state = null;
  }
}

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile?>(ProfileNotifier.new);

/// Profilden hesaplanan günlük plan (profil yoksa ya da geçersizse null).
final dailyPlanProvider = Provider<DailyPlan?>((ref) {
  final p = ref.watch(profileProvider);
  if (p == null) return null;
  try {
    return CalorieCalculator.plan(p);
  } on ValidationException {
    return null;
  }
});

// ---------------------------------------------------------------- besinler

/// Tüm besinler (paket içi + özel).
final allFoodsProvider = Provider<List<Food>>((ref) {
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(foodRepositoryProvider).all;
});

/// Türkçe karakter duyarsız arama. Boş sorgu → boş liste.
final foodSearchProvider = Provider.family<List<Food>, String>((ref, query) {
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(foodRepositoryProvider).search(query);
});

final foodByIdProvider = Provider.family<Food?, String>((ref, id) {
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(foodRepositoryProvider).byId(id);
});

final customFoodsProvider = Provider<List<Food>>((ref) {
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(foodRepositoryProvider).customFoods;
});

class FoodActions {
  FoodActions(this._ref);
  final Ref _ref;

  /// Özel besin ekler/günceller (id boşsa atanır). [ValidationException] fırlatabilir.
  Future<Food> saveCustom(Food food) async {
    final saved = await _ref.read(foodRepositoryProvider).saveCustom(food);
    _ref.read(customFoodsRevisionProvider.notifier).bump();
    return saved;
  }

  Future<void> deleteCustom(String id) async {
    await _ref.read(foodRepositoryProvider).deleteCustom(id);
    _ref.read(customFoodsRevisionProvider.notifier).bump();
  }
}

final foodActionsProvider = Provider<FoodActions>(FoodActions.new);

// ---------------------------------------------------------------- günlük

/// Günün öğün kayıtları (ekleme sırasıyla). Parametre: herhangi bir `DateTime`;
/// gün bazında çözülür (tutarlı önbellek için `dateOnly(...)` verin).
final entriesForDayProvider =
    Provider.family<List<MealEntry>, DateTime>((ref, day) {
  ref.watch(diaryRevisionProvider);
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(diaryRepositoryProvider).entriesForDay(day);
});

/// Günün toplam kcal/makrosu.
final dayTotalsProvider = Provider.family<Nutrition, DateTime>((ref, day) {
  ref.watch(diaryRevisionProvider);
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(diaryRepositoryProvider).totalsForDay(day);
});

/// Günün özeti: toplam + öğün kırılımı + (profil varsa) hedef ve kalan kcal.
final daySummaryProvider = Provider.family<DaySummary, DateTime>((ref, day) {
  ref.watch(diaryRevisionProvider);
  ref.watch(customFoodsRevisionProvider);
  final repo = ref.watch(diaryRepositoryProvider);
  return DaySummary(
    date: dateOnly(day),
    consumed: repo.totalsForDay(day),
    byMeal: repo.totalsByMeal(day),
    plan: ref.watch(dailyPlanProvider),
  );
});

/// Tek kaydın besin değeri.
final entryNutritionProvider =
    Provider.family<Nutrition, MealEntry>((ref, entry) {
  ref.watch(customFoodsRevisionProvider);
  return ref.watch(diaryRepositoryProvider).nutritionOf(entry);
});

class DiaryActions {
  DiaryActions(this._ref);
  final Ref _ref;

  void _bump() => _ref.read(diaryRevisionProvider.notifier).bump();

  /// Öğün kaydı ekler. [ValidationException] fırlatabilir.
  Future<MealEntry> add({
    required DateTime date,
    required MealType mealType,
    required String foodId,
    required double amount,
    required FoodUnit unit,
    String? servingName,
  }) async {
    final e = await _ref.read(diaryRepositoryProvider).add(
          date: date,
          mealType: mealType,
          foodId: foodId,
          amount: amount,
          unit: unit,
          servingName: servingName,
        );
    _bump();
    return e;
  }

  Future<void> update(MealEntry entry) async {
    await _ref.read(diaryRepositoryProvider).update(entry);
    _bump();
  }

  Future<void> delete(MealEntry entry) async {
    await _ref.read(diaryRepositoryProvider).delete(entry);
    _bump();
  }
}

final diaryActionsProvider = Provider<DiaryActions>(DiaryActions.new);

// ---------------------------------------------------------------- su

final waterLogsProvider = Provider.family<List<WaterLog>, DateTime>((ref, day) {
  ref.watch(waterRevisionProvider);
  return ref.watch(waterRepositoryProvider).logsForDay(day);
});

/// Günün toplam su miktarı (ml).
final waterTotalProvider = Provider.family<int, DateTime>((ref, day) {
  ref.watch(waterRevisionProvider);
  return ref.watch(waterRepositoryProvider).totalMlForDay(day);
});

class WaterActions {
  WaterActions(this._ref);
  final Ref _ref;

  Future<WaterLog> add(DateTime date, int ml) async {
    final l = await _ref.read(waterRepositoryProvider).add(date, ml);
    _ref.read(waterRevisionProvider.notifier).bump();
    return l;
  }

  Future<void> delete(WaterLog log) async {
    await _ref.read(waterRepositoryProvider).delete(log);
    _ref.read(waterRevisionProvider.notifier).bump();
  }
}

final waterActionsProvider = Provider<WaterActions>(WaterActions.new);

// ---------------------------------------------------------------- kilo

/// Tüm kilo kayıtları, tarihe göre artan.
final weightLogsProvider = Provider<List<WeightLog>>((ref) {
  ref.watch(weightRevisionProvider);
  return ref.watch(weightRepositoryProvider).all();
});

/// En son kilo kaydı (yoksa null).
final latestWeightProvider = Provider<WeightLog?>((ref) {
  final all = ref.watch(weightLogsProvider);
  return all.isEmpty ? null : all.last;
});

class WeightActions {
  WeightActions(this._ref);
  final Ref _ref;

  /// Günde tek kayıt; aynı güne yazmak üzerine yazar. [ValidationException] fırlatabilir.
  Future<void> put(DateTime day, double kg) async {
    await _ref.read(weightRepositoryProvider).put(day, kg);
    _ref.read(weightRevisionProvider.notifier).bump();
  }

  Future<void> delete(DateTime day) async {
    await _ref.read(weightRepositoryProvider).delete(day);
    _ref.read(weightRevisionProvider.notifier).bump();
  }
}

final weightActionsProvider = Provider<WeightActions>(WeightActions.new);

// ---------------------------------------------------------------- yedek

class DataActions {
  DataActions(this._ref);
  final Ref _ref;

  /// Tüm kullanıcı verisinin JSON metni (dosyaya yazma/paylaşma arayüzün işi).
  String exportJson() => _ref.read(backupServiceProvider).exportJson();

  /// Veriyi yedekten geri yükler (mevcut veri değişir). Bozuk dosyada
  /// [FormatException]; bu durumda mevcut veri korunur.
  Future<void> importJson(String json) async {
    await _ref.read(backupServiceProvider).importJson(json);
    _refreshAll();
  }

  /// Tüm kullanıcı verisini siler.
  Future<void> resetAll() async {
    await _ref.read(backupServiceProvider).resetAll();
    _refreshAll();
  }

  void _refreshAll() {
    _ref.invalidate(profileProvider);
    _ref.read(customFoodsRevisionProvider.notifier).bump();
    _ref.read(diaryRevisionProvider.notifier).bump();
    _ref.read(waterRevisionProvider.notifier).bump();
    _ref.read(weightRevisionProvider.notifier).bump();
  }
}

final dataActionsProvider = Provider<DataActions>(DataActions.new);
