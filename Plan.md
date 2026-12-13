# Harcama Takibi: İçerik ve Geliştirme Planı

## Mevcut durum

Uygulama tek ekran gibi hissettiriyor. Ana sayfa her şeyi taşıyor: aylık toplam,
gelir özeti, bütçe kartları, yıllık grafik ve kayıt listesi. Diğer ekranlar
(Trend, Ayarlar, Kategori bütçeleri, Tekrarlayan kayıtlar, Aylık profil) ya
yan menünün içinde ya da Ayarlar'ın altında gizli. Tasarruf hedefi ve ileriye
dönük planlama hiç yok.

## Hedef

Uygulamayı alt gezinme çubuğuyla beş ana sayfaya bölmek. Her sayfa tek bir
soruya cevap versin:

| Sekme | Soru | İçerik |
|---|---|---|
| **Ana Sayfa** | Bu ay ne oldu? | Ay seçici, toplamlar, bütçe kartları, kayıt listesi (mevcut sayfa) |
| **Gelir-Gider** | Param nereden geliyor, nereye gidiyor? | Son 6 ayın gelir/gider sütun grafiği, tasarruf oranı, gelir kaynakları ve gider kategorileri dağılımı |
| **Tasarruf** | Hedeflerime ne kadar yaklaştım? | Tasarruf hedefleri (ad, hedef tutar, son tarih, renk), para ekleme/çekme, ilerleme halkası, ayda ne kadar biriktirmek gerektiği |
| **Planlama** | Bu ayın kalanında ne yapmalıyım? | Beklenen gelir, bütçe, planlanan tasarruf, günlük harcanabilir tutar, ay içindeki yaklaşan tekrarlayan kayıtlar, kategori bütçelerinin durumu |
| **Analiz** | Uzun vadede nasıl gidiyorum? | Mevcut Trend sayfası (6/12 ay çizgi grafik) |

Ayarlar, ana sayfadaki menü düğmesinin yerine gelen ayarlar düğmesinden
açılır. Yan menü kaldırılır.

## Veri

- **Tasarruf hedefleri**: Yeni `SavingsGoal` modeli. Tekrarlayan kayıtlar
  gibi `SharedPreferences` içinde JSON olarak saklanır ve yedeğe eklenir.
  Eski yedekler, hedef alanı olmadan da açılmaya devam eder.
  Hedefe eklenen para bir harcama sayılmaz; gider toplamlarını değiştirmez.
- **Beklenen aylık gelir**: Planlama için yeni bir ayar. Ayın gerçek geliri
  daha yüksekse gerçek gelir kullanılır.
- Veritabanı şeması değişmez; migration gerekmez.

## Hesaplamalar (saf fonksiyonlar, test edilir)

- `monthPlan`: gelir (beklenen ya da gerçek), harcanan, bütçe, kalan,
  kalan gün sayısı, günlük harcanabilir tutar, planlanan tasarruf.
- `upcomingRecurring`: seçili ayda henüz eklenmemiş tekrarlayan kayıtlar.
- `SavingsGoal.monthlyNeeded`: son tarihe kadar kalan tutarın aylara bölümü.
- `savingsRate`: (gelir − gider) / gelir.

## Görsel iyileştirmeler

- Material 3 `NavigationBar`, tema renkleriyle uyumlu.
- Tüm yeni sayfalarda aynı kart dili: 16 px köşe, kart rengi, küçük soluk
  başlık, kalın değer.
- Tasarruf hedeflerinde dairesel ilerleme halkası.
- Gelir-Gider sayfasında yan yana gelir/gider sütunları.
- Boş durumlar: ne yapılacağını söyleyen kısa metin ve eylem düğmesi.
- Hareket azaltma ayarına uyan giriş animasyonları (mevcut `entrance`).

## Uygulama sırası

1. Model, saklama ve yedek: `SavingsGoal`, provider metotları, beklenen gelir.
2. Hesaplama fonksiyonları ve testleri.
3. Alt gezinme kabuğu (`MainShell`), yan menünün kaldırılması.
4. Tasarruf sayfası (liste, hedef ekleme/düzenleme, para ekleme/çekme).
5. Planlama sayfası.
6. Gelir-Gider sayfası.
7. Tema ve görsel düzenlemeler.
8. `flutter analyze` ve `flutter test`.

## Sonraya kalanlar

- Hedeflere otomatik aylık katkı (tekrarlayan tasarruf).
- Ana ekran widget'ında tasarruf hedefi.
- Kategori bazında aylık plan şablonları.
