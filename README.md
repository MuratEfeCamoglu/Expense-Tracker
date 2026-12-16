<p align="center">
  <img src="expense_tracker/assets/icon/icon.png" alt="Expense Tracker simgesi" width="96" />
</p>

<h1 align="center">Expense Tracker</h1>

<p align="center">
  Gelir ve giderlerini kaydet, bütçeni planla, nereye ne harcadığını tek bakışta gör.<br/>
  <b>Tamamen çevrimdışı</b>: hesap yok, sunucu yok, bütün veriler telefonda kalır.
</p>

<p align="center">
  <img src="docs/screenshots/home_light.png" alt="Ana sayfa" width="200" />
  <img src="docs/screenshots/add_expense.png" alt="Kayıt ekleme" width="200" />
  <img src="docs/screenshots/planning.png" alt="Planlama ve harcama takvimi" width="200" />
  <img src="docs/screenshots/home_dark.png" alt="Ana sayfa, koyu tema" width="200" />
</p>

---

## Uygulamada neler var

Uygulama alttaki menüde dört sekmeden oluşur. Ortadaki **+** düğmesi her yerden yeni kayıt açar.

### 🏠 Ana Sayfa: bu ay ne oldu?

- Üstteki `‹ ARALIK 2026 ›` seçiciyle aylar arasında gezilir. Seçili ay, Planlama sekmesindeki takvimi de belirler.
- Ayın toplam harcaması, geçen aya göre değişimi (`▼ %14 · −₺3.861`) ve gelir varsa **Gelir · Gider · Net** özeti.
- **Günlük ortalama** ve **ay sonu tahmini**: bu hızla devam edilirse bütçenin aşılıp aşılmayacağı.
- Aylık bütçe ve kategori bütçeleri için ilerleme çubukları. %80'den sonra turuncu, aşılınca kırmızı.
- Yılın her ayı için kategori renklerine göre **yığılmış çubuk grafik**. Bir aya dokununca o ayın **harcama dağılımı** (halka grafik + kategori listesi) açılır.
- Sağ üstte **Analiz** (son 6/12 ayın trend grafiği) ve **Ara** (tüm kayıtlarda ad/tutar araması; tarih, kategori ve tutar filtreleri).

### ⇅ Gelir-Gider: para nereden gelip nereye gitti?

Son altı ayın gelir ve gider karşılaştırması, ayın **tasarruf oranı**, **gelir kaynakları** ve **gider kategorileri**.

### 🐷 Tasarruf: hedefler

Tatil, acil durum fonu, yeni telefon… Hedef tutar ve isteğe bağlı son tarih girilir, **Para ekle** ile birikim işlenir. Son tarih varsa her ay ne kadar ayrılması gerektiği hesaplanır.

### 📅 Planlama: ayı yönet

- Bütçeden ya da beklenen gelirden kalanı ayın kalan günlerine bölen **"bugünden itibaren günlük"** harcama hakkı.
- **Bu ayın planı**: beklenen gelir, aylık bütçe, harcanan ve planlanan tasarruf. Tasarruf hedeflerinin bu ay istediği tutarla karşılaştırılır.
- **Harcama takvimi**: her günün harcaması gün hücresinde, haftanın toplamı en sağ sütunda. Çok harcanan günler daha koyu renkte. Bir güne ya da haftaya dokununca tam tutar gösterilir.
- Bu ay eklenecek **tekrarlayan ödemeler** ve **kategori bütçeleri**.

### ➕ Kayıt ekleme

<img src="docs/screenshots/add_expense.png" alt="Kayıt ekleme ekranı" width="200" align="right" />

- **Gider / Gelir**, büyük tutar alanı ve **₺ / $ / €** seçimi. Dövizde kur sorulur ve kayıt ₺ karşılığıyla saklanır.
- Kategori adı yazılabilir ya da simgeli ızgaradan seçilebilir. Izgarada daha önce kullanılan kategoriler ve hazır kategoriler (market, kira, kahve, abonelikler…) yer alır.
- Renk, tarih, **fiş fotoğrafı** (kamera ya da galeri) ve **Her ay tekrarla**.
- Fiş fotoğrafındaki **toplam tutar cihaz üzerinde okunur** (ML Kit, internet gerekmez) ve tutar alanına yazılır.
- Listedeki bir kayda dokunarak düzenle, kaydırarak sil. Silme **Geri al** ile geri alınabilir.
- **+** düğmesine uzun basınca son kayıtlar tek dokunuşla tekrar eklenir. Android'de uygulama simgesine uzun basınca **Harcama ekle / Gelir ekle** kısayolları çıkar.

<br clear="right"/>

### ⚙️ Ayarlar ve diğerleri

| | |
| --- | --- |
| 🔔 **Bildirimler** | Bütçe %80'i ve %100'ü geçince uyarı; isteğe bağlı günlük hatırlatma |
| 🔁 **Tekrarlayan kayıtlar** | Kira, maaş, abonelik her ay kendiliğinden eklenir; kaçırılan aylar açılışta tamamlanır |
| 🔒 **Uygulama kilidi** | Açılışta ve arka plandan dönüşte parmak izi, yüz veya ekran kilidi |
| 💾 **Yedekleme** | Kayıtlar ve bütçeler JSON dosyası olarak paylaşılır, başka telefona geri yüklenir (fiş fotoğrafları hariç) |
| 📤 **CSV** | Türkçe Excel ve Google E-Tablolar'da doğrudan açılan dışa aktarma |
| 📱 **Ana ekran widget'ı** | Android'de bu ayın harcaması ve kalan bütçe |
| 🌗 **Tema** | Açık ve koyu tema; sistemde animasyonlar kapalıysa hareketler atlanır |

<p align="center">
  <img src="docs/screenshots/monthly_profile.png" alt="Aylık harcama dağılımı" width="200" />
  <img src="docs/screenshots/cash_flow.png" alt="Gelir-Gider" width="200" />
  <img src="docs/screenshots/savings.png" alt="Tasarruf hedefleri" width="200" />
  <img src="docs/screenshots/trend.png" alt="Trend analizi" width="200" />
</p>

---

## Kurulum

Gerekenler: **Flutter 3.50+**, **Java 17** ve Android SDK. Komutlar `expense_tracker/` klasöründe çalıştırılır.

```bash
cd expense_tracker
flutter pub get --enforce-lockfile   # pubspec.lock'taki sürümlerle
flutter run                          # bağlı telefonda debug modda
flutter run --profile                # gerçek akıcılığı görmek için
flutter test                         # tüm testler, cihaz gerekmez
```

> Debug modda uygulama yavaş çalışır ve takılır; bu normaldir. Hızı değerlendirmek için `--profile` ya da `--release` kullanın.

### APK ve imzalama

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

`android/key.properties` yoksa APK debug anahtarıyla imzalanır; böyle bir APK mağazaya yüklenemez. Kendi anahtarınız için:

```bash
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
cp android/key.properties.example android/key.properties   # içine şifreleri yazın
```

Bu iki dosya git'e eklenmez. Anahtarı ve şifreleri güvenli bir yerde yedekleyin: kaybolursa uygulama aynı imzayla güncellenemez.

CI (`.github/workflows/flutter.yml`) imzalı APK için şu secret'ları kullanır: `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Secret yoksa debug anahtarıyla derler.

> ⚠️ Telefondaki verileri korumak için güncellemeyi `adb install -r app-release.apk` ile yapın. `flutter install` önce uygulamayı kaldırır ve **kayıtları siler**.

---

## Geliştirme

### Proje yapısı

```
expense_tracker/lib/
├── main.dart          # Giriş noktası, tema, başlangıç servisleri
├── database/          # SQLite tablosu ve göçler
├── models/            # Kayıt, tekrarlayan kural, tasarruf hedefi
├── providers/         # ExpenseProvider: durum, aylık dizin, bütçe uyarıları
├── screens/           # main_shell (sekmeler), ana sayfa, ekleme, planlama,
│                      # gelir-gider, tasarruf, trend, arama, ayarlar…
├── services/          # Bildirim, kilit, widget, kısayol, fiş saklama ve OCR
├── utils/             # Plan/takvim, trend, karşılaştırma, CSV, yedek, biçimleme
└── widgets/           # Kartlar, grafikler, takvim, kayıt satırı, animasyonlar
```

### Kullanılan paketler

| Alan | Paket |
| --- | --- |
| Veri | `sqflite`, `shared_preferences` |
| Durum | `provider` |
| Grafik ve hareket | `fl_chart`, `flutter_animate` |
| Liste etkileşimi | `flutter_slidable`, `flutter_colorpicker` |
| Bildirim | `flutter_local_notifications`, `timezone`, `flutter_timezone` |
| Fiş | `image_picker`, `path_provider`, `google_mlkit_text_recognition` |
| Dosya | `share_plus`, `file_picker` |
| Sistem | `local_auth`, `quick_actions` |
| Yazı tipi | Inter, uygulamaya gömülü (`google_fonts`) |

### Testler

`test/` altındaki testler model ve hesaplamaları, gerçek SQLite üzerinde veritabanı göçlerini (`sqflite_common_ffi`), ekranları, küçük telefonda taşma olmamasını, kilidi, dövizi, fiş okumayı ve planlama/takvim hesaplarını kapsar.

### Ekran görüntülerini yenileme

README'deki görüntüler cihaz olmadan, örnek verilerle üretilir:

```bash
cd expense_tracker
flutter test screenshots/readme_screenshots_test.dart   # docs/screenshots/ altına yazar
```

Uygulama simgesi için `assets/icon/` içindeki görseli değiştirip `dart run flutter_launcher_icons` çalıştırın.

---

## Lisans

Murat Efe Çamoğlu tarafından geliştirilmiştir. Inter yazı tipi [SIL Open Font License](expense_tracker/google_fonts/OFL.txt) ile lisanslıdır.
