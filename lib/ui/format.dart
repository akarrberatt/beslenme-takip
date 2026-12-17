import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../domain/domain.dart';

/// Tüm sayı/tarih biçimleri tek yerde (tr_TR: binlik nokta, ondalık virgül).
final _intFmt = NumberFormat('#,##0', 'tr_TR');
final _dec1Fmt = NumberFormat('#,##0.#', 'tr_TR');
final _dec2Fmt = NumberFormat('#,##0.##', 'tr_TR');

/// Tam sayıya yuvarlanmış: 1.340
String fmtInt(num v) => _intFmt.format(v.round());

/// En çok 1 ondalık: 72,5 · 6,3 · 98
String fmtDec(num v) => _dec1Fmt.format(v);

/// En çok 2 ondalık (porsiyon miktarı: 0,5 · 1,25).
String fmtAmount(num v) => _dec2Fmt.format(v);

/// "+1,5" / "−0,6" biçiminde işaretli ondalık.
String fmtSigned(num v) {
  final s = _dec1Fmt.format(v.abs());
  if (v.abs() < 0.05) return '0';
  return v < 0 ? '−$s' : '+$s';
}

/// Kullanıcının yazdığı "72,5" ya da "72.5" metnini sayıya çevirir (yoksa null).
double? parseNum(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// Alanlara yazılacak sayı metni: "72,5" (binlik ayraç yok).
String fieldNum(num v) {
  final s = v == v.roundToDouble() ? v.round().toString() : v.toString();
  return s.replaceAll('.', ',');
}

String fmtDayLong(DateTime d) =>
    DateFormat('EEEE, d MMMM', 'tr_TR').format(d);

String fmtDayShort(DateTime d) => DateFormat('EEE d MMM', 'tr_TR').format(d);

String fmtDayTitle(DateTime d) =>
    DateFormat('d MMMM y, EEEE', 'tr_TR').format(d);

String fmtWeekday(DateTime d) => DateFormat('EEEE', 'tr_TR').format(d);

/// Grafik ekseni için üç harfli, birbirinden ayrışan gün adı (Pzt…Paz).
String fmtWeekdayShort(DateTime d) =>
    const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][d.weekday - 1];

String fmtDayMonth(DateTime d) => DateFormat('d MMM', 'tr_TR').format(d);

String fmtBackupName(DateTime d) =>
    'beslenme-yedek-${dayKey(d)}.json';

/// Hareket azaltma açıkken süre 0 (animasyon.md §3).
Duration sure(BuildContext c, Duration normal) =>
    MediaQuery.disableAnimationsOf(c) ? Duration.zero : normal;

/// Günün saatine göre varsayılan öğün (akis.md §3).
MealType mealForHour(int hour) {
  if (hour >= 5 && hour < 10) return MealType.breakfast;
  if (hour >= 10 && hour < 15) return MealType.lunch;
  if (hour >= 15 && hour < 21) return MealType.dinner;
  return MealType.snack;
}

/// Besinin değeri hesaplanmış (tarif) tahmin mi? Kaynak "hesaplanmış:" ile başlar.
bool isApproxFood(Food? f) => f != null && f.source.startsWith('hesaplanmış:');

/// Kayıt miktarı: "150 g" ya da "2 × 1 dilim · 56 g".
String entryAmountText(Food food, MealEntry e) {
  final grams = food.gramsFor(e.amount, e.unit, servingName: e.servingName);
  if (e.unit == FoodUnit.gram) return '${fmtAmount(e.amount)} g';
  final name = e.servingName ?? food.servingFor(e.unit)?.name ?? e.unit.label;
  final g = grams == null ? '' : ' · ${fmtInt(grams)} g';
  return '${fmtAmount(e.amount)} × $name$g';
}
