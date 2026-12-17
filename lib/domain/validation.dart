/// Girdi doğrulama hatası. [errors]: alan adı -> Türkçe hata mesajı.
class ValidationException implements Exception {
  ValidationException(this.errors);

  final Map<String, String> errors;

  @override
  String toString() => 'ValidationException: ${errors.values.join('; ')}';
}

/// Saat dilimi/saat farkından bağımsız, yalnız tarih içeren yerel [DateTime].
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 'yyyy-MM-dd' anahtarı (günlük kayıtların saklama anahtarı).
String dayKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime parseDayKey(Object? value) {
  if (value is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    final d = DateTime.parse(value);
    return DateTime(d.year, d.month, d.day);
  }
  throw FormatException('Geçersiz tarih: $value');
}

double readDouble(Map<String, dynamic> json, String key) {
  final v = json[key];
  if (v is num && v.isFinite) return v.toDouble();
  throw FormatException('Geçersiz sayı alanı: $key');
}

String readString(Map<String, dynamic> json, String key) {
  final v = json[key];
  if (v is String) return v;
  throw FormatException('Geçersiz metin alanı: $key');
}
