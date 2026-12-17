import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';

/// Su sayacı "toplam şu kadar olsun" der; domain yalnız kayıt ekleme/silme sunar.
/// Burada yalnız o ikisi sıralanır (hesap yok): artışta fark kadar kayıt eklenir,
/// azalışta son kayıtlardan geriye doğru silinir; kalan fazlalık yeni kayıt olur.
Future<void> setWaterTotal(WidgetRef ref, DateTime day, int targetMl) async {
  final d = dateOnly(day);
  final actions = ref.read(waterActionsProvider);
  final logs = [...ref.read(waterLogsProvider(d))];
  var total = ref.read(waterTotalProvider(d));
  if (targetMl < 0) targetMl = 0;
  if (targetMl > WaterLog.maxDayMl) targetMl = WaterLog.maxDayMl;
  if (targetMl == total) return;

  if (targetMl > total) {
    var diff = targetMl - total;
    while (diff > 0) {
      final part = diff > WaterLog.maxMl ? WaterLog.maxMl : diff;
      await actions.add(d, part);
      diff -= part;
    }
    return;
  }

  // Azalt: en son kayıttan başlayarak sil.
  for (var i = logs.length - 1; i >= 0 && total > targetMl; i--) {
    final log = logs[i];
    await actions.delete(log);
    total -= log.ml;
  }
  if (total < targetMl) {
    // Son silinen kayıt hedefi aştıysa artığı geri ekle.
    await actions.add(d, targetMl - total);
  }
}
