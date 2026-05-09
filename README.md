# 📊 Flutter Expense Tracker

Bu proje, **Flutter** ve **Isar Database** kullanılarak geliştirilmiş, kullanıcıların günlük harcamalarını takip etmelerine ve bütçelerini yönetmelerine olanak tanıyan modern bir harcama takip uygulamasıdır.

## ✨ Özellikler

* **Harcama Yönetimi:** Yeni harcamalar ekleyebilir, mevcut harcamaları düzenleyebilir veya silebilirsiniz.
* **Kategorizasyon:** Harcamalarınızı türlerine göre ayırarak daha iyi bir genel bakış elde edebilirsiniz.
* **Grafiksel Analiz:** Harcamalarınızı aylık bazda grafikler (bar chart) üzerinden görselleştirebilirsiniz.
* **Yerel Veri Depolama:** **Isar Database** entegrasyonu sayesinde verileriniz cihazınızda güvenle saklanır.
* **Profil ve Ayarlar:** Aylık bütçe özeti ve uygulama ayarlarını yönetebileceğiniz özel sayfalar.
* **Dinamik Tema:** Kullanıcı dostu ve modern bir arayüz tasarımı.

## 🛠️ Kullanılan Teknolojiler

* **Framework:** [Flutter](https://flutter.dev/)
* **Dil:** [Dart](https://dart.dev/)
* **Veritabanı:** [Isar](https://isar.dev/) (NoSQL, hızlı ve güvenli yerel depolama)
* **State Management:** [Provider](https://pub.dev/packages/provider)
* **Grafikler:** [fl_chart](https://pub.dev/packages/fl_chart)

## 📂 Proje Yapısı

Uygulamanın kaynak kodları `lib/` klasörü altında şu şekilde organize edilmiştir:
* `database/`: Isar veritabanı yapılandırması ve CRUD işlemleri (`expense_database.dart`).
* `models/`: Harcama veri modelleri (`expense.dart`).
* `providers/`: Uygulama durum yönetimi (state management) mantığı (`expense_provider.dart`).
* `screens/`: Uygulamanın sayfaları (Ana Sayfa, Harcama Ekleme, Ayarlar, Aylık Profil).
* `widgets/`: Özel grafikler, çekmece (drawer) ve liste öğeleri gibi tekrar kullanılabilir bileşenler.

## 🚀 Kurulum ve Çalıştırma

1.  Sisteminizde Flutter SDK'nın kurulu olduğundan emin olun.
2.  Projeyi klonlayın veya indirin.
3.  Terminalde proje dizinine gidin ve bağımlılıkları yükleyin:
    ```bash
    flutter pub get
    ```
4.  Isar kod oluşturucuyu çalıştırın (model değişiklikleri için):
    ```bash
    dart run build_runner build
    ```
5.  Uygulamayı başlatın:
    ```bash
    flutter run
    ```

## 📄 Lisans

Bu proje Murat Efe Çamoğlu tarafından geliştirilmiştir.
