<p align="center">
  <img src="expense_tracker/assets/icon/icon.png" alt="Expense Tracker simgesi" width="96" style="border-radius: 22px;" />
</p>

<h1 align="center">Expense Tracker</h1>

<p align="center">
  Harcamalarınızı kategori ve renklerle takip eden, aylık dağılımı grafiklerle gösteren sade bir Flutter uygulaması.<br/>
  Tüm veriler cihazda saklanır; internet bağlantısı gerekmez.
</p>

<p align="center">
  <img src="docs/screenshots/home_light.png" alt="Ana ekran (açık tema)" width="240" />
  &nbsp;
  <img src="docs/screenshots/monthly_profile.png" alt="Aylık harcama profili" width="240" />
  &nbsp;
  <img src="docs/screenshots/trend.png" alt="Trend grafiği" width="240" />
  &nbsp;
  <img src="docs/screenshots/home_dark.png" alt="Ana ekran (koyu tema)" width="240" />
</p>

## ✨ Özellikler

### 📅 Aylık özet ve yıllık grafik
Ana ekranın üstünde seçili ayın toplam harcaması yer alır; `‹ ›` oklarıyla aylar arasında gezilebilir. Altındaki yıllık bar grafikte her ay, kategorilerin renkleriyle **üst üste yığılmış** olarak gösterilir. Böylece hangi ayda neye ne kadar harcandığı tek bakışta görülür. Seçili ay vurgulanır; aylık profile geçmek için bir aya ait çubuğa ya da ay adına dokunulur.

### ✨ Animasyonlar
Sayfalar arası Material **shared-axis** geçişi, `+` düğmesinden ekleme sayfasına **container transform** ile açılış. Ana ekranda toplam tutar sayarak güncellenir, kartlar ve kayıtlar sırayla kayarak belirir (yalnızca yeni eklenen kayıt animasyonlanır), bütçe çubukları dolarak açılır, bütçe aşıldığında yüzde etiketi sallanır, grafik çubukları yeni yüksekliğe yumuşakça geçer. Kayıtlar kategori renginde baş harf rozetiyle gösterilir, dokununca hafifçe küçülür. Sistemde "animasyonları kapat" açıksa hareketler atlanır.

### 📉 Günlük ortalama ve ay sonu tahmini
Ana ekranda seçilen ayın günlük ortalama harcaması gösterilir. İçinde bulunulan ayda ortalama bugüne kadarki kayıtlardan hesaplanır ve **ay sonu tahmini** bu hızla devam edildiğinde ayın nereye varacağını gösterir (ayın ilerisine tarihlenmiş kayıtlar tahminin altına inilmesini engeller). Tahmin aylık bütçeyi aşıyorsa kırmızı gösterilir ve aşım tutarı yazılır. Geçmiş aylarda tahminin yerine en çok harcama yapılan gün görünür.

### 📈 Trend
Yan menü → **Trend**, son 6 veya 12 ayın harcamasını çizgi grafikte gösterir; gelir varsa yeşil çizgiyle, aylık ortalama kesikli çizgiyle eklenir. Altındaki listede her ayın toplamı ve bir önceki aya göre değişimi yer alır.

### 💰 Gelir ve net bakiye
Kayıt eklerken **Gider / Gelir** seçilebilir. Gelirler listede yeşil ve `+` işaretiyle görünür; grafiğe, aylık profile ve bütçelere dahil edilmez. Seçili ayda gelir varsa ana ekranda **Gelir · Gider · Net** özeti çıkar.

### 📈 Geçen ayla karşılaştırma
Ana ekranda seçili ayın harcaması bir önceki ayla karşılaştırılır (`▲ %12 · +₺1.234`); artış kırmızı, azalış yeşil gösterilir. Aylık profilde aynı karşılaştırma her kategori için ayrıca yapılır; geçen ay olmayan kategoriler **Yeni** olarak işaretlenir.

### 🎯 Aylık ve kategori bütçeleri
Ayarlar sayfasından aylık bir bütçe ve **Kategori bütçeleri** sayfasından her kategori için ayrı limit belirlenebilir. Ana ekranda her bütçe için harcanan tutar, kalan ya da aşılan miktar ve bir ilerleme çubuğu gösterilir; çubuk %80'den sonra turuncuya, bütçe aşılınca kırmızıya döner.

### 🔔 Bildirimler
- **Bütçe uyarıları** (varsayılan açık): içinde bulunulan ayda bir harcama aylık ya da kategori bütçesinin %80'ini veya tamamını geçirdiğinde bildirim gönderilir.
- **Günlük hatırlatma** (varsayılan kapalı): seçilen saatte "Harcamalarını girdin mi?" bildirimi. Pil tasarrufu için Android bunu birkaç dakika gecikmeyle gösterebilir.

Bildirim izni ilgili ayar ilk açıldığında istenir.

### 🔍 Arama
Ana ekrandaki 🔍 düğmesi tüm aylarda kategori adına veya tutara göre arar; sonuçlar yazdıkça güncellenir, eşleşen kayıt sayısı ve toplamı (gelir ve gider karışıksa net tutar) gösterilir. Büyük/küçük harf ve `İ/I/ı/i` farkı gözetilmez. Sonuçlar da kaydırılarak düzenlenebilir veya silinebilir.

Arama çubuğundaki **Filtrele** düğmesi tarih aralığı, kategori (birden çok seçilebilir) ve en az / en çok tutar filtrelerini açar. Filtreler aramayla birlikte ya da tek başına kullanılabilir; düğmedeki rozet kaç filtre grubunun açık olduğunu gösterir.

### 🔁 Tekrarlayan kayıtlar
Kira, abonelik, maaş gibi her ay aynı olan kayıtlar için kayıt eklerken **Her ay tekrarla** açılır. Kayıt her ayın aynı günü otomatik eklenir; ay o günden kısaysa (ör. 31 → Şubat) ayın son gününe düşer. Uygulama birkaç ay açılmazsa kaçırılan aylar ilk açılışta eklenir. Ayarlar → **Tekrarlayan kayıtlar** listesinden tekrar durdurulabilir; önceden eklenen kayıtlar silinmez. Tekrar ayarları yedek dosyasına da dahildir.

### 📤 CSV dışa aktarma
Ayarlar → **Dışa aktar (CSV)** tüm kayıtları `harcamalar_YYYY-AA-GG.csv` dosyası olarak paylaşım menüsüne gönderir (Dosyalar, Drive, e-posta…). Her satırda `Gelir`/`Gider` türü yer alır. Dosya `;` ayraçlı ve virgüllü ondalıklıdır; Türkçe Excel ve Google E-Tablolar'da doğrudan açılır.

### 💾 Yedekleme ve geri yükleme
Ayarlar → **Yedekle** tüm kayıtları ve bütçe ayarlarını `harcama_yedek_YYYY-AA-GG.json` dosyası olarak paylaşım menüsüne gönderir (Drive, Dosyalar, e-posta…). **Yedekten geri yükle** ile seçilen dosya, onay alındıktan sonra mevcut kayıtların yerine yüklenir. Bu sayede veriler yeni bir telefona taşınabilir.

### 🥧 Aylık harcama profili
Seçilen ayın harcamaları kategorilere göre gruplanır ve pasta grafikte yüzde olarak gösterilir; grafiğin ortasında aylık toplam yer alır. Listede her kategorinin tutarı, harcama sayısı ve payı görünür. Kategori listesi **tarih, renk, isim veya tutara** göre sıralanabilir; tarih, isim ve tutar düğmelerine tekrar dokunmak sıralamayı tersine çevirir.

### ➕ Harcama ekleme ve düzenleme
Her harcamanın bir tutarı (₺, `42,50` ya da `42.50` biçiminde), bir kategori adı, bir kategori rengi ve bir tarihi vardır. Daha önce kullanılan kategoriler alanın altında listelenir; birine dokunmak adını ve rengini doldurur. Listedeki bir kayda dokunarak ya da sola kaydırarak **düzenleyebilir** ✏️, kaydırıp **silebilirsiniz** 🗑️; silme işlemi çıkan bildirimdeki **Geri al** ile geri alınabilir.

### 💱 Döviz
Tutar alanının solundaki simgeye dokunarak **₺, $ veya €** seçilir. Döviz seçilince "1 $ = ? ₺" kuru sorulur (son girilen kur hatırlanır) ve kayıt ₺ karşılığıyla saklanır; toplamlar, grafikler ve bütçeler ₺ üzerinden çalışır. Listede ₺ tutarın altında ödenen döviz tutarı görünür. Kur internetten çekilmez.

### 🧾 Fiş fotoğrafı
Ekleme/düzenleme ekranından kamerayla çekilen ya da galeriden seçilen fiş kayda eklenir; listede küçük resmi görünür, dokununca büyütülebilir tam ekran açılır. Fotoğraflar uygulamanın kendi klasöründe tutulur; kaydı silinen fotoğraflar sonraki açılışta temizlenir. Fotoğraflar JSON yedeğine **dahil değildir**.

### 📱 Ana ekran widget'ı (Android)
Ana ekrana eklenen **Bu ay** widget'ı bu ayın harcamasını ve aylık bütçe varsa kalan (ya da aşılan) tutarı gösterir; dokununca uygulama açılır. Uygulama her kayıt veya bütçe değişikliğinde widget'ı günceller; yeni ay, uygulama açıldığında yansır.

### ⚡ Hızlı ekleme
Ana ekrandaki **+** düğmesine uzun basınca son kullanılan kayıtlar (kategori + tutar) listelenir; birine dokunmak onu bugünün tarihiyle tekrar ekler, çıkan bildirimdeki **Geri al** kaydı siler. Android'de uygulama simgesine uzun basınca **Harcama ekle** ve **Gelir ekle** kısayolları doğrudan ekleme ekranını açar.

### 🔒 Uygulama kilidi
Ayarlar → **Uygulama kilidi** açıkken uygulama açılışta ve arka plandan dönüşte parmak izi, yüz tanıma veya cihazın ekran kilidi (PIN/desen) ister. Açmak ve kapatmak da doğrulama gerektirir; cihazda ekran kilidi yoksa açılamaz.

### 🌗 Açık ve koyu tema
Ayarlar sayfasından koyu tema açılıp kapatılabilir; seçim uygulama yeniden açıldığında da korunur.

<p align="center">
  <img src="docs/screenshots/add_expense.png" alt="Harcama ekleme ekranı" width="240" />
  &nbsp;
  <img src="docs/screenshots/search.png" alt="Arama" width="240" />
  &nbsp;
  <img src="docs/screenshots/search_filters.png" alt="Arama filtreleri" width="240" />
  &nbsp;
  <img src="docs/screenshots/drawer.png" alt="Yan menü" width="240" />
</p>

## 🛠️ Kullanılan Teknolojiler

| Alan | Paket |
| --- | --- |
| Framework | [Flutter](https://flutter.dev/) / [Dart](https://dart.dev/) |
| Veritabanı | [sqflite](https://pub.dev/packages/sqflite) (cihazda SQLite) |
| Durum yönetimi | [provider](https://pub.dev/packages/provider) |
| Grafikler | [fl_chart](https://pub.dev/packages/fl_chart) |
| Animasyonlar | [flutter_animate](https://pub.dev/packages/flutter_animate), [animations](https://pub.dev/packages/animations) |
| Kaydırma aksiyonları | [flutter_slidable](https://pub.dev/packages/flutter_slidable) |
| Renk seçici | [flutter_colorpicker](https://pub.dev/packages/flutter_colorpicker) |
| Tema, bütçe ve bildirim tercihleri | [shared_preferences](https://pub.dev/packages/shared_preferences) |
| CSV paylaşımı | [share_plus](https://pub.dev/packages/share_plus) |
| Yedek dosyası seçimi | [file_picker](https://pub.dev/packages/file_picker) |
| Bildirimler | [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications), [timezone](https://pub.dev/packages/timezone), [flutter_timezone](https://pub.dev/packages/flutter_timezone) |
| Fiş fotoğrafı | [image_picker](https://pub.dev/packages/image_picker), [path_provider](https://pub.dev/packages/path_provider) |
| Uygulama kilidi | [local_auth](https://pub.dev/packages/local_auth) |
| Simge kısayolları | [quick_actions](https://pub.dev/packages/quick_actions) |
| Yazı tipi | [Inter](https://rsms.me/inter/) (uygulamaya gömülü, [google_fonts](https://pub.dev/packages/google_fonts) ile) |

## 📂 Proje Yapısı

```
expense_tracker/lib/
├── main.dart                  # Uygulama girişi, açık/koyu tema tanımları
├── database/
│   └── expense_database.dart  # SQLite tablo yapısı ve CRUD işlemleri
├── models/
│   ├── expense.dart           # Gelir/gider kayıt modeli
│   └── recurring.dart         # Aylık tekrarlayan kayıt kuralı
├── providers/
│   └── expense_provider.dart  # Durum yönetimi, aylık toplamlar, grafik verisi
├── screens/
│   ├── home_page.dart             # Ana ekran: aylık toplam, yıllık grafik, liste
│   ├── monthly_profile_page.dart  # Pasta grafik ve sıralanabilir kategori listesi
│   ├── add_expense_page.dart      # Harcama ekleme / düzenleme
│   ├── expense_search.dart        # Tüm kayıtlarda arama
│   ├── category_budgets_page.dart # Kategori başına bütçe
│   ├── recurring_page.dart        # Tekrarlayan kayıtlar listesi
│   ├── trend_page.dart            # 6/12 aylık trend grafiği
│   └── settings_page.dart         # Tema, bütçe, bildirimler, CSV, yedekleme
├── services/
│   ├── app_lock.dart              # Biyometrik / ekran kilidi doğrulaması
│   ├── month_widget.dart          # Android ana ekran widget'ına veri gönderimi
│   ├── notification_service.dart  # Bütçe uyarısı ve günlük hatırlatma bildirimleri
│   ├── receipts.dart              # Fiş fotoğraflarını saklama ve temizleme
│   └── shortcuts.dart             # Uygulama simgesi kısayolları
├── widgets/
│   ├── app_lock_gate.dart     # Kilit ekranı (açılış ve arka plandan dönüş)
│   ├── budget_card.dart       # Bütçe ilerleme kartı
│   ├── change_text.dart       # Geçen aya göre değişim etiketi
│   ├── expense_chart.dart     # Yığılmış aylık bar grafik
│   ├── expense_item.dart      # Kaydırılabilir harcama kartı
│   ├── filter_sheet.dart      # Arama filtreleri paneli
│   ├── motion.dart            # Giriş animasyonu, sayan tutar, basma efekti
│   ├── quick_add_sheet.dart   # Uzun basınca açılan hızlı ekleme paneli
│   ├── receipt_view.dart      # Fiş küçük resmi ve tam ekran görünüm
│   └── custom_drawer.dart     # Yan menü
└── utils/
    ├── backup.dart            # JSON yedek üretme ve okuma
    ├── budget_alert.dart      # %80 / %100 eşik kontrolü
    ├── comparison.dart        # Aylar arası değişim hesabı
    ├── csv.dart               # CSV üretimi
    ├── filter.dart            # Tarih / kategori / tutar filtresi
    ├── trend.dart             # Aylık toplamlar, günlük ortalama, ay sonu tahmini
    └── format.dart            # ₺ biçimleme ve tutar ayrıştırma
```

## 🚀 Kurulum ve Çalıştırma

Flutter 3.50 veya üstü ve Java 17 gerekir (Android: Gradle 9.5, AGP 9.3.1, Kotlin 2.4.20). Tüm komutlar `expense_tracker/` klasöründe çalıştırılır. Paket sürümleri `pubspec.lock` ile sabitlenmiştir; CI `flutter pub get --enforce-lockfile` ile bu dosyadan sapmayı reddeder. Paket güncellemek için `flutter pub upgrade` çalıştırıp değişen `pubspec.lock` dosyasını commit edin.

```bash
cd expense_tracker
flutter pub get      # bağımlılıkları pubspec.lock'taki sürümlerle yükle
flutter run          # bağlı cihazda veya emülatörde çalıştır
flutter test         # testleri çalıştır
```

Testler `test/` altında: `widget_test.dart` (model, yardımcılar, ekranlar), `data_layer_test.dart` (gerçek SQLite üzerinde veritabanı CRUD'u, v3 → v5 göçü, provider sorguları, bütçe uyarıları, hızlı ekleme), `app_lock_test.dart` (kilit ekranı davranışı), `currency_receipt_test.dart` (döviz, fiş, widget verisi). Veritabanı testleri `sqflite_common_ffi` ile geçici bir klasörde çalışır; cihaz gerekmez.

Android release APK almak için:

```bash
flutter build apk --release
# çıktı: build/app/outputs/flutter-apk/app-release.apk
```

### Release imzası

`android/key.properties` yoksa release APK debug anahtarıyla imzalanır (derleme uyarı verir). Böyle bir APK mağazaya yüklenemez. Kendi anahtarınızla imzalamak için:

```bash
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

```bash
cp android/key.properties.example android/key.properties
```

`android/key.properties` içine şifreleri yazın. Bu dosya ve `.jks` git'e eklenmez; anahtarı ve şifreleri güvenli bir yerde yedekleyin, kaybedilirse aynı uygulama güncellenemez.

CI'da imzalı APK için depoya şu GitHub Actions secret'larını ekleyin: `ANDROID_KEYSTORE_BASE64` (`base64 -w0 android/upload-keystore.jks` çıktısı), `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Secret yoksa CI debug anahtarıyla derler.

Cihazdaki verileri silmeden güncellemek için APK'yı `adb install -r` ile kurun. `flutter install` önce uygulamayı kaldırdığı için cihazdaki kayıtları siler.

## 🖼️ Ekran Görüntülerini Yenileme

README'deki görüntüler cihaz kullanılmadan, örnek verilerle bilgisayarda üretilir:

```bash
cd expense_tracker
flutter test screenshots/readme_screenshots_test.dart
```

Görüntüler `docs/screenshots/` klasörüne yazılır. Uygulama simgesini değiştirmek için `expense_tracker/assets/icon/` içindeki görselleri güncelleyip `dart run flutter_launcher_icons` komutunu çalıştırın.

## 📄 Lisans

Bu proje Murat Efe Çamoğlu tarafından geliştirilmiştir. Inter yazı tipi [SIL Open Font License](expense_tracker/google_fonts/OFL.txt) ile lisanslıdır.
