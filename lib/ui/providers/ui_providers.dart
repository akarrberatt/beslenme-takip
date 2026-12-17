/// Yalnız arayüz durumu ve sunum amaçlı türetilmiş okumalar.
/// İş mantığı (hesap, doğrulama, depolama) burada DEĞİL: `lib/data` ve
/// `lib/domain` kullanılır.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';

/// "Bugün" (yerel gün). Gece yarısını geçince yeni güne döner.
class TodayNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    final now = DateTime.now();
    _schedule(now);
    return dateOnly(now);
  }

  void _schedule(DateTime now) {
    _timer?.cancel();
    final next = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      final n = DateTime.now();
      state = dateOnly(n);
      _schedule(n);
    });
  }

  /// Uygulama ön plana dönünce çağrılır (uyku sonrası gün değişmiş olabilir).
  void refresh() {
    final n = DateTime.now();
    if (dateOnly(n) != state) state = dateOnly(n);
    _schedule(n);
  }
}

final todayProvider =
    NotifierProvider<TodayNotifier, DateTime>(TodayNotifier.new);

/// Halka dolum animasyonu (A1) oturum başına bir kez oynar.
class RingIntroNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void markPlayed() => state = true;
}

final ringIntroPlayedProvider =
    NotifierProvider<RingIntroNotifier, bool>(RingIntroNotifier.new);

/// Besin ekle ekranındaki "son / sık kullanılan" listeleri için günlükten türetilir.
class FoodUsage {
  const FoodUsage({required this.recent, required this.frequent, required this.last});

  /// En son kullanılandan eskiye, besin başına tek kayıt.
  final List<String> recent;

  /// Kullanım sayısına göre çoktan aza.
  final List<String> frequent;

  /// Besin id -> o besinin son kaydı (hızlı ekleme son porsiyonla yapılır).
  final Map<String, MealEntry> last;
}

final foodUsageProvider = Provider<FoodUsage>((ref) {
  ref.watch(diaryRevisionProvider);
  final all = ref.watch(diaryRepositoryProvider).all(); // tarih + id sıralı
  final last = <String, MealEntry>{};
  final counts = <String, int>{};
  final order = <String>[];
  for (final e in all.reversed) {
    counts[e.foodId] = (counts[e.foodId] ?? 0) + 1;
    if (!last.containsKey(e.foodId)) {
      last[e.foodId] = e;
      order.add(e.foodId);
    }
  }
  final frequent = [...order]
    ..sort((a, b) {
      final c = counts[b]!.compareTo(counts[a]!);
      return c != 0 ? c : order.indexOf(a).compareTo(order.indexOf(b));
    });
  return FoodUsage(recent: order, frequent: frequent, last: last);
});

/// Bir özel besin günlükte kaç kayıtta geçiyor (silme uyarısı için).
final customFoodUsageCountProvider = Provider.family<int, String>((ref, id) {
  ref.watch(diaryRevisionProvider);
  return ref
      .watch(diaryRepositoryProvider)
      .all()
      .where((e) => e.foodId == id)
      .length;
});

/// Geçmiş grafiği için tek gün noktası.
class DayPoint {
  const DayPoint(this.date, this.kcal, this.hasEntries);
  final DateTime date;
  final double kcal;
  final bool hasEntries;
}

/// Son [n] gün (bugün dahil), eskiden yeniye.
final historyPointsProvider = Provider.family<List<DayPoint>, int>((ref, n) {
  final today = ref.watch(todayProvider);
  return [
    for (var i = n - 1; i >= 0; i--)
      () {
        final d = DateTime(today.year, today.month, today.day - i);
        final entries = ref.watch(entriesForDayProvider(d));
        final totals = ref.watch(dayTotalsProvider(d));
        return DayPoint(d, totals.kcal, entries.isNotEmpty);
      }(),
  ];
});

/// İlk açılış akışı sürerken (profil kaydedildi ama 3. adım gösteriliyor) yönlendirici
/// kullanıcıyı Bugün ekranına atmasın diye tutulan bayrak.
class OnboardingActiveNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final onboardingActiveProvider =
    NotifierProvider<OnboardingActiveNotifier, bool>(OnboardingActiveNotifier.new);
