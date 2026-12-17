/// Arayüzdeki tüm Türkçe metinler tek yerde (kart: BESLENME-03 madde 6).
/// Sayı/tarih biçimleri `format.dart` içindedir (tr_TR).
abstract final class S {
  // ---- genel
  static const appTitle = 'Beslenme Takip';
  static const ok = 'Tamam';
  static const cancel = 'Vazgeç';
  static const save = 'Kaydet';
  static const add = 'Ekle';
  static const delete = 'Sil';
  static const undo = 'Geri al';
  static const back = 'Geri';
  static const next = 'Devam';
  static const retry = 'Tekrar dene';
  static const change = 'Değiştir';
  static const kcal = 'kcal';
  static const approx = 'yaklaşık';
  static const approxHint =
      'Bu değer hesaplanmış bir tahmindir (tarif ya da porsiyon gramajı).';
  static const customBadge = 'Özel';
  static const deletedFood = 'Silinmiş besin';
  static const notFoundFood = 'Besin bulunamadı';

  // ---- gezinme
  static const navToday = 'Bugün';
  static const navHistory = 'Geçmiş';
  static const navSettings = 'Ayarlar';

  // ---- öğünler
  static const mealShort = {
    'breakfast': 'Kahvaltı',
    'lunch': 'Öğle',
    'dinner': 'Akşam',
    'snack': 'Ara öğün',
  };
  static String addToMeal(String meal) => '$meal ekle';
  static String mealAddTooltip(String meal) => '$meal öğününe ekle';
  static String addedToMeal(String food, String meal) =>
      '$food $meal öğününe eklendi';
  static const emptyMeal = 'Henüz bir şey eklenmedi';
  static const expandMeal = 'Öğünü aç';
  static const collapseMeal = 'Öğünü kapat';

  // ---- onboarding
  static String stepOf(int n) => 'Adım $n / 3';
  static const onbTitle1 = 'Seni tanıyalım';
  static const onbSexHint = 'Yalnızca günlük enerji tahmini için kullanılır.';
  static const sex = 'Cinsiyet';
  static const sexRequired = 'Cinsiyet seç.';
  static const age = 'Yaş';
  static const ageSuffix = 'yıl';
  static const height = 'Boy';
  static const heightSuffix = 'cm';
  static const weight = 'Kilo';
  static const weightSuffix = 'kg';
  static const onbTitle2 = 'Hareket düzeyin ve hedefin';
  static const activity = 'Hareket düzeyi';
  static const goal = 'Hedef';
  static const calculate = 'Hesapla';
  static const onbTitle3 = 'Günlük hedefin hazır';
  static const estimatedDaily = 'Tahmini günlük enerji hedefin';
  static const floorNote = 'Hedef alt sınıra sabitlendi.';
  static const start = 'Başla';
  static const disclaimerShort =
      'Bu değerler tahmindir; doktor ya da diyetisyen tavsiyesi değildir.';
  static const saveFailed = 'Kaydedilemedi. Tekrar dene.';
  static String ageError(String domainMsg) => domainMsg;
  static const fieldRequired = 'Bu alan boş bırakılamaz.';
  static const fieldNumber = 'Geçerli bir sayı gir.';
  static const negativeNotAllowed = 'Negatif değer girilemez.';
  static const waterLine = 'Su';
  static String waterRow(String ml) => 'Su: $ml ml';

  // ---- makrolar
  static const protein = 'Protein';
  static const carbs = 'Karbonhidrat';
  static const fat = 'Yağ';
  static const proteinShort = 'P';
  static const carbsShort = 'K';
  static const fatShort = 'Y';

  // ---- bugün
  static const todayTitle = 'Bugün';
  static const kcalLeft = 'kcal kaldı';
  static const kcalOver = 'kcal fazla';
  static const consumed = 'Alınan';
  static const target = 'Hedef';
  static const firstFoodHint = 'İlk besinini ekleyerek günü başlat.';
  static String overBanner(String n) => 'Bugünkü hedefini $n kcal aştın.';
  static String overBannerPast(String n) => 'O gün hedefini $n kcal aştın.';
  static String goalPercent(int n) => 'Hedefin yüzde $n';
  static const goalOf = 'Hedefin';
  static const addFood = 'Besin ekle';
  static const dayReadError = 'Bugünün kayıtları okunamadı.';
  static const dayReadErrorHelp = 'Uygulamayı yeniden açmayı dene.';
  static String macroOver(String g) => '+$g g';
  static String deletedSnack(String food) => '$food silindi';

  // ---- su
  static const water = 'Su';
  static const waterEmptyHint = 'Bir bardağa dokunarak başla.';
  static const waterGoalDone = 'Su hedefi tamam';
  static const waterLess = 'Bir bardak azalt';
  static const waterMore = '+250 ml';
  static const waterMaxNote = 'Günlük su sınırına ulaştın (10.000 ml).';
  static String waterOver(int ml) => '+$ml ml fazla';
  static String glassLabel(int n, String state) => '$n. bardak, $state';
  static const glassFull = 'dolu';
  static const glassHalf = 'yarım';
  static const glassEmpty = 'boş';

  // ---- besin ekle
  static const searchHint = 'Besin ara (örn. yumurta)';
  static const clearSearch = 'Aramayı temizle';
  static const chipRecent = 'Son kullanılanlar';
  static const chipFrequent = 'Sık kullanılanlar';
  static const chipCustom = 'Özel besinlerim';
  static const noHistoryTitle = 'Henüz besin eklemedin';
  static const noHistoryBody = 'Yukarıdan ara ya da kendi besinini oluştur.';
  static String noResultTitle(String q) => '“$q” için sonuç yok';
  static const noResultBody =
      'Yazımı değiştirmeyi dene ya da kendi besinini oluştur.';
  static const createCustomFromSearch = 'Özel besin olarak ekle';
  static const notFoundCta = 'Aradığını bulamadın mı?';
  static const createCustom = 'Özel besin oluştur';
  static const foodLoadError = 'Besin listesi yüklenemedi.';
  static const quickAdd = 'Hızlı ekle';
  static String quickAddFood(String f) => 'Hızlı ekle: $f';
  static String foodOptions(String f) => 'Seçenekler: $f';
  static const chooseMeal = 'Öğünü seç';
  static const noCustomTitle = 'Henüz özel besinin yok';
  static const noCustomBody =
      'Listede olmayan bir besini kendin oluşturabilirsin.';
  static String per100(String kcal) => '100 g · $kcal kcal';
  static String per100gKcal(String kcal) => '100 g\'da $kcal kcal';
  static const editCustom = 'Düzenle';
  static String customDeleted(String f) => '$f silindi';
  static const customInUseTitle = 'Bu besin günlükte kullanılıyor';
  static String customInUseBody(int n) =>
      'Bu besin $n öğün kaydında geçiyor. Silersen o kayıtlar 0 kcal olarak sayılır ve "Silinmiş besin" görünür.';
  static const deleteAnyway = 'Yine de sil';
  static const deleteCustomTitle = 'Özel besin silinsin mi?';
  static const deleteCustomBody = 'Bu besin listeden kaldırılır.';

  // ---- porsiyon
  static const unitGram = 'Gram';
  static const unitPiece = 'Adet';
  static const unitPortion = 'Porsiyon';
  static const unitMissing = 'Bu besin için tanımlı değil';
  static const amount = 'Miktar';
  static const amountInvalid = 'Miktar 0\'dan büyük olmalı.';
  static String amountTooBig(String max) => 'Miktar en fazla $max olabilir.';
  static const decrease = 'Azalt';
  static const increase = 'Artır';
  static String willExceed(String n) =>
      'Bunu eklersen bugünkü hedefin $n kcal aşılır.';
  static String addToMealButton(String meal) => '$meal ekle';
  static const saveEdit = 'Kaydet';
  static String gramsApprox(String g) => '≈ $g g';
  static String servingLine(String name, String g) => '$name = $g g';

  // ---- özel besin
  static const customTitle = 'Özel besin';
  static const customName = 'Besin adı';
  static const customNameHint = 'Örn. Annemin mercimek köftesi';
  static const baseAmount = 'Baz miktar';
  static const base100g = '100 g';
  static const baseHint =
      'Aşağıdaki değerleri bu miktar için gir (100 g için).';
  static const energyKcal = 'Enerji (kcal)';
  static const proteinG = 'Protein (g)';
  static const carbsG = 'Karbonhidrat (g)';
  static const fatG = 'Yağ (g)';
  static const servingDefs = 'Porsiyon tanımı (isteğe bağlı)';
  static const pieceGrams = '1 adet = … g';
  static const portionGrams = '1 porsiyon = … g';
  static const nameLength = 'Ad 2 ile 60 karakter arasında olmalı.';
  static const inconsistentMacros =
      'Girdiğin makrolar, kalori değerinden farklı görünüyor. Kontrol et.';
  static String inconsistentMacrosDetail(String hesap, String girilen) =>
      'Girdiğin makrolar, kalori değerinden farklı görünüyor. Kontrol et. '
      'Makrolardan hesaplanan: $hesap kcal, girdiğin: $girilen kcal. Yine de kaydedebilirsin.';
  static const discardTitle = 'Vazgeçilsin mi?';
  static const discardBody = 'Girdiğin bilgiler silinecek.';
  static const keepEditing = 'Devam et';
  static const discard = 'Vazgeç';
  static const duplicateTitle = 'Bu adla bir besin zaten var.';
  static const duplicateBody = 'Yine de kaydet?';
  static const saveAnyway = 'Yine de kaydet';
  static const customSaveError = 'Besin kaydedilemedi.';

  // ---- geçmiş
  static const historyTitle = 'Geçmiş';
  static const days7 = '7 gün';
  static const days30 = '30 gün';
  static const calorieChart = 'Kalori grafiği';
  static String targetLabel(String n) => 'Hedef $n';
  static String avgLine(String avg, int logged, int total) =>
      'Günlük ortalama $avg kcal · $logged / $total gün kayıtlı';
  static const avgNone = 'Henüz kayıtlı gün yok';
  static const needThreeDays = 'Eğilim için en az 3 gün kayıt gerekir.';
  static const historyEmptyTitle = 'Burada henüz bir şey yok';
  static const historyEmptyBody =
      'Birkaç gün besin kaydedince eğilimin burada görünür.';
  static const showTable = 'Tabloyu göster';
  static const weightChart = 'Kilo grafiği';
  static const weightEmptyTitle = 'Henüz kilo kaydın yok';
  static const weightEmptyBody = 'Kilonu ekleyerek değişimini izle.';
  static const addWeight = 'Kilo ekle';
  static const weightDialogTitle = 'Kilo ekle';
  static const date = 'Tarih';
  static String weightChange(String delta, int days) => '$delta kg ($days gün)';
  static const dayNoRecord = 'Kayıt yok';
  static const historyLoadError = 'Geçmiş okunamadı.';
  static const weightNeedTwo = 'Eğilim için en az 2 kilo kaydı gerekir.';
  static const weightSaved = 'Kilo kaydedildi.';

  // ---- gün detayı
  static const dayDetail = 'Gün detayı';
  static const futureDay = 'Geleceğe gün eklenemez.';

  // ---- ayarlar
  static const settingsTitle = 'Ayarlar';
  static const secProfile = 'Profil';
  static const editProfile = 'Profili düzenle';
  static const secGoal = 'Hedef';
  static const changeGoal = 'Hedefi değiştir';
  static const waterGoal = 'Su hedefi';
  static const waterGoalDialog = 'Günlük su hedefi';
  static const secLook = 'Görünüm';
  static const theme = 'Tema';
  static const themeSystem = 'Sistem';
  static const themeLight = 'Açık';
  static const themeDark = 'Koyu';
  static const secData = 'Veri';
  static const exportJson = 'Verileri dışa aktar (JSON)';
  static const exportCopied =
      'Yedek panoya kopyalandı. İstediğin bir yere yapıştırıp saklayabilirsin.';
  static const exportFailed = 'Yedek kopyalanamadı. Tekrar dene.';
  static const exportHelp = 'Panoya kopyalanır';
  static const resetData = 'Verilerimi sıfırla';
  static const resetTitle = 'Tüm veriler silinsin mi?';
  static const resetBody =
      'Profilin, öğün kayıtların, kilo geçmişin ve özel besinlerin bu cihazdan silinir. Bu işlem geri alınamaz. İstersen önce yedek al.';
  static const resetBackupFirst = 'Önce yedek al';
  static const resetConfirmCheck = 'Anladım';
  static const resetYes = 'Evet, sil';
  static const secAbout = 'Hakkında';
  static const importantNote = 'Önemli not';
  static const importantNoteBody =
      'Bu uygulamadaki değerler tahmindir ve doktor ya da diyetisyen tavsiyesi değildir. Sağlıkla ilgili kararlar için bir uzmana danış.';
  static const version = 'Sürüm 1.0.0 · Verilerin yalnızca bu cihazda tutulur.';
  static const profileSaved = 'Profil kaydedildi.';
  static const updateGoalTitle = 'Hedefin güncellensin mi?';
  static const updateGoalBody =
      'Profilin değişti. Hedefin yeni bilgilere göre otomatik hesaplanır.';
  static const goalSaved = 'Hedef kaydedildi.';

  // ---- hedefi elle ayarla
  static const manualGoal = 'Hedefi elle ayarla';
  static const dailyCalories = 'Günlük kalori';
  static const manualGoalHint =
      'Günlük kalorini ve makro yüzdelerini kendin belirle. Toplam her zaman %100 kalır.';
  static String autoGoalIs(String kcal) => 'Otomatik hesap: $kcal kcal';
  static String manualGoalFloor(String kcal) => 'En az $kcal kcal';
  static const manualBadge = 'Elle ayarlandı';
  static const backToAuto = 'Otomatiğe dön';
  static const autoShort = 'Otomatik';
  static String manualShort(String kcal) => 'Elle · $kcal kcal';
  static const macroTotal = 'Toplam %100';
  static String macroPct(String ad, int pct) => '$ad yüzde $pct';
  static String macroMore(String ad) => '$ad yüzdesini artır';
  static String macroLess(String ad) => '$ad yüzdesini azalt';
  static const kcalMore = 'Kaloriyi artır';
  static const kcalLess = 'Kaloriyi azalt';
  static const goalAutoRestored = 'Hedef otomatiğe döndü.';

  // ---- ortak durumlar
  static const loadErrorTitle = 'Bir şeyler ters gitti.';
  static const noPlanTitle = 'Hedef bulunamadı';
  static const noPlanBody = 'Hedefini hesaplamak için profilini tamamla.';
}
