/// Alan (domain) sabit listeleri. Türkçe etiketler arayüz için `label` ile gelir.
library;

/// JSON'dan enum okurken bilinmeyen değerde [FormatException] fırlatır.
T enumByName<T extends Enum>(List<T> values, Object? name, String field) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw FormatException('Geçersiz $field: $name');
}

enum Sex {
  female('Kadın'),
  male('Erkek');

  const Sex(this.label);
  final String label;
}

/// Aktivite düzeyi ve TDEE çarpanı.
enum ActivityLevel {
  sedentary(1.2, 'Hareketsiz', 'Masa başı, az hareket'),
  light(1.375, 'Hafif aktif', 'Haftada 1-3 gün egzersiz'),
  moderate(1.55, 'Orta aktif', 'Haftada 3-5 gün egzersiz'),
  active(1.725, 'Çok aktif', 'Haftada 6-7 gün egzersiz'),
  veryActive(1.9, 'Aşırı aktif', 'Günde iki antrenman / ağır fiziksel iş');

  const ActivityLevel(this.factor, this.label, this.description);
  final double factor;
  final String label;
  final String description;
}

/// Hedef ve günlük kalori ayarı (kcal).
enum Goal {
  lose(-500, 'Kilo ver'),
  maintain(0, 'Kilonu koru'),
  gain(300, 'Kilo al');

  const Goal(this.deltaKcal, this.label);
  final int deltaKcal;
  final String label;
}

enum MealType {
  breakfast('Kahvaltı'),
  lunch('Öğle yemeği'),
  dinner('Akşam yemeği'),
  snack('Ara öğün');

  const MealType(this.label);
  final String label;
}

/// Besin miktarı birimi. [json] foods_tr.json içindeki `birim` alanıdır.
enum FoodUnit {
  gram('gram', 'g'),
  piece('adet', 'adet'),
  portion('porsiyon', 'porsiyon');

  const FoodUnit(this.json, this.label);
  final String json;
  final String label;

  static FoodUnit fromJson(Object? value) {
    for (final u in values) {
      if (u.json == value) return u;
    }
    throw FormatException('Geçersiz birim: $value');
  }
}
