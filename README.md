# Beslenme Takip

Flutter ile yazılmış, Türkçe ve **tamamen çevrimdışı** çalışan bir kalori ve makro takip uygulaması.
Hesap açmak gerekmez, internet bağlantısı kullanılmaz; bütün veriler cihazda kalır.

<p align="center">
  <img src="screenshots/bugun.png" width="240" alt="Bugün ekranı">
  &nbsp;
  <img src="screenshots/ogun-ve-su.png" width="240" alt="Öğünler ve su takibi">
  &nbsp;
  <img src="screenshots/ayarlar.png" width="240" alt="Ayarlar ekranı">
</p>

## Özellikler

- **Kişisel kalori hedefi:** Yaş, boy, kilo, cinsiyet ve hareket düzeyinden Mifflin-St Jeor formülüyle günlük ihtiyaç hesaplanır. Kilo vermek, korumak ya da almak için hedef ayarlanır; istenirse hedef elle de girilebilir.
- **Öğün takibi:** Kahvaltı, öğle, akşam ve ara öğün. Her besin gram ya da porsiyonla eklenir; kalori, protein, karbonhidrat ve yağ anında hesaplanır.
- **251 besinlik Türkçe veritabanı:** Değerler USDA FoodData Central'dan alınmıştır. Mercimek çorbası, pilav, börek gibi Türk yemekleri bu bileşenlerden hesaplanmıştır. Her kayıt kaynağını taşır.
- **Türkçe arama:** "yumurta", "YUMURTA", "yumurtali" gibi yazımlar aynı sonuçları bulur.
- **Özel besin:** Veritabanında olmayan bir besin kendi değerleriyle eklenebilir.
- **Su takibi:** Bardak bardak su sayacı ve ayarlanabilir günlük su hedefi.
- **Geçmiş:** 7 ve 30 günlük kalori grafiği, kilo grafiği ve gün gün ayrıntı.
- **Açık / koyu tema**, hareket azaltma ayarına saygı, büyük dokunma alanları.
- **Yedekleme:** Bütün veriler tek tıkla JSON olarak dışa aktarılabilir.

## İndir

- **Android uygulaması:** [Beslenme-Takip.apk](apk/Beslenme-Takip.apk) (23 MB). Telefonda kurarken "bilinmeyen kaynaklardan yükleme" izni istenir.
- **Proje sunumu:** [Beslenme-Takip-Sunum.pptx](sunum/Beslenme-Takip-Sunum.pptx)

## Kullanılan teknolojiler

| Alan | Paket |
|---|---|
| Arayüz | Flutter (Material 3), `go_router` |
| Durum yönetimi | `flutter_riverpod` |
| Yerel veritabanı | `hive_ce` |
| Grafikler | `fl_chart` |
| Tarih ve sayı biçimi | `intl` (Türkçe yerel ayar) |

## Proje yapısı

```
lib/
  domain/   Saf Dart: modeller, doğrulama, kalori ve makro hesabı, Türkçe metin katlama
  data/     Hive depoları, yedekleme servisi, Riverpod provider'ları
  ui/       Ekranlar, bileşenler, tema
assets/
  foods/    Paket içi besin veritabanı (100 g başına değerler)
  fonts/    Roboto (çevrimdışı çalışsın diye pakete dahil)
tool/foods/ Besin veritabanını USDA verisinden üreten betik
test/       Birim ve arayüz testleri
```

## Çalıştırma

Gereken: Flutter 3.29 / Dart 3.7 ya da daha yenisi.

```bash
flutter pub get
flutter run              # bağlı cihazda ya da emülatörde
flutter run -d chrome    # tarayıcıda
```

Derleme:

```bash
flutter build apk        # Android
flutter build web        # Web (çıktı: build/web)
```

## Testler

```bash
flutter analyze
flutter test
```

Hesaplama, veri katmanı, arama, yedekleme ve ekranlar için toplam 115 test var.

## Besin verisi

Değerler **USDA FoodData Central (SR Legacy, 2018-04)** kaydından alınır; bu veri kamu malıdır.
Her kaydın `kaynak` alanı FDC kimliğini taşır. Türk yemekleri USDA bileşenlerinden hesaplanır
(`kaynak: "hesaplanmış: ..."`). Porsiyon gramajları ve tarif verimleri yaklaşıktır.

Veritabanını yeniden üretmek için:

```bash
node tool/foods/build_foods.mjs <usda_csv_klasoru> assets/foods/foods_tr.json
```

## Notlar

- Uygulama Android ve web'de denendi. iOS kodu projede var ama Mac olmadığı için derlenip denenmedi.
- Uygulamadaki besin değerleri bilgi amaçlıdır; tıbbi ya da diyetisyen tavsiyesi yerine geçmez.
