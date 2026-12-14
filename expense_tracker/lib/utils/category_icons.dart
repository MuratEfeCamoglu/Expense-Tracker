import 'package:material_ui/material_ui.dart';

/// Icon for a category and, for known services, their brand colour.
typedef CategoryStyle = ({IconData icon, int? brandColor});

/// One rule: any of [keywords] in the category name picks [icon].
/// Keywords with a space are matched as a phrase; others match a word that
/// equals them or, when 4+ letters long, starts with them.
class _Rule {
  final List<String> keywords;
  final IconData icon;
  final int? brand;

  const _Rule(this.keywords, this.icon, [this.brand]);
}

// Services first, so "YouTube Premium" is YouTube and not a generic
// subscription.
const _rules = [
  // Video and music
  _Rule(['youtube', 'yt premium'], Icons.smart_display, 0xFFFF0000),
  _Rule(['spotify'], Icons.graphic_eq, 0xFF1DB954),
  _Rule(['netflix'], Icons.movie_filter, 0xFFE50914),
  _Rule(['disney'], Icons.auto_awesome_motion, 0xFF113CCF),
  _Rule(['prime video', 'amazon prime', 'prime'], Icons.live_tv, 0xFF00A8E1),
  _Rule(['apple music'], Icons.music_note, 0xFFFA243C),
  _Rule(['apple tv'], Icons.tv, 0xFF000000),
  _Rule(['deezer'], Icons.equalizer, 0xFFA238FF),
  _Rule(['exxen'], Icons.live_tv, 0xFFFFC400),
  _Rule(['blutv', 'blu tv'], Icons.live_tv, 0xFF0091FF),
  _Rule(['gain'], Icons.live_tv, 0xFF6E3BF5),
  _Rule(['tabii'], Icons.live_tv, 0xFF00B4AA),
  _Rule(['twitch'], Icons.videogame_asset, 0xFF9146FF),
  _Rule(['tidal'], Icons.graphic_eq, 0xFF000000),
  _Rule(['audible', 'storytel'], Icons.headphones, 0xFFFF7800),
  _Rule(['tod', 'beinsports', 'bein'], Icons.sports_soccer, 0xFF5A2D82),
  _Rule(['mubi'], Icons.theaters, 0xFF001489),
  _Rule(['hbo', 'max'], Icons.live_tv, 0xFF002BE7),
  // AI and software
  _Rule(['claude', 'anthropic'], Icons.auto_awesome, 0xFFD97757),
  _Rule(['chatgpt', 'openai', 'gpt'], Icons.psychology, 0xFF10A37F),
  _Rule(['gemini'], Icons.auto_awesome, 0xFF4285F4),
  _Rule(['copilot', 'github'], Icons.code, 0xFF24292F),
  _Rule(['cursor'], Icons.terminal, 0xFF000000),
  _Rule(['midjourney'], Icons.brush, 0xFF000000),
  _Rule(['notion'], Icons.description, 0xFF000000),
  _Rule(['figma'], Icons.design_services, 0xFFA259FF),
  _Rule(['adobe', 'photoshop', 'lightroom'], Icons.brush, 0xFFFA0F00),
  _Rule(['canva'], Icons.palette, 0xFF00C4CC),
  _Rule(['office', 'microsoft', 'onedrive'], Icons.grid_view, 0xFFD83B01),
  _Rule(['icloud'], Icons.cloud, 0xFF3693F3),
  _Rule(['google one', 'google drive'], Icons.cloud, 0xFF4285F4),
  _Rule(['dropbox'], Icons.cloud_queue, 0xFF0061FF),
  _Rule(['duolingo'], Icons.translate, 0xFF58CC02),
  _Rule(['linkedin'], Icons.work, 0xFF0A66C2),
  // Games
  _Rule(['playstation', 'ps plus', 'psn'], Icons.sports_esports, 0xFF003791),
  _Rule(['xbox', 'game pass'], Icons.sports_esports, 0xFF107C10),
  _Rule(['steam'], Icons.sports_esports, 0xFF1B2838),
  _Rule(['nintendo'], Icons.sports_esports, 0xFFE60012),
  // Phone and internet
  _Rule(['turkcell'], Icons.smartphone, 0xFFFFC900),
  _Rule(['vodafone'], Icons.smartphone, 0xFFE60000),
  _Rule(
    ['türk telekom', 'turk telekom', 'telekom'],
    Icons.smartphone,
    0xFF00A7E1,
  ),
  _Rule(['superonline'], Icons.wifi, 0xFFFFC900),
  // Shopping and delivery
  _Rule(['trendyol'], Icons.shopping_bag, 0xFFF27A1A),
  _Rule(['hepsiburada'], Icons.shopping_bag, 0xFFFF6000),
  _Rule(['amazon'], Icons.shopping_bag, 0xFFFF9900),
  _Rule(['yemeksepeti'], Icons.delivery_dining, 0xFFFA0050),
  _Rule(['getir'], Icons.delivery_dining, 0xFF5D3EBC),
  _Rule(['trendyol go', 'migros hemen'], Icons.delivery_dining, 0xFFF27A1A),
  _Rule(['n11'], Icons.shopping_bag, 0xFF6F2C91),
  _Rule(['ikea'], Icons.weekend, 0xFF0058A3),
  _Rule(['starbucks'], Icons.local_cafe, 0xFF00704A),
  _Rule(['uber'], Icons.local_taxi, 0xFF000000),
  // Generic spending
  _Rule(['kira geliri'], Icons.home_work),
  _Rule(['abonelik', 'üyelik', 'subscription'], Icons.subscriptions),
  _Rule([
    'market',
    'migros',
    'bim',
    'a101',
    'şok',
    'carrefour',
    'manav',
    'bakkal',
  ], Icons.shopping_cart),
  _Rule([
    'yemek',
    'restoran',
    'lokanta',
    'öğle',
    'akşam',
    'burger',
    'pizza',
    'döner',
  ], Icons.restaurant),
  _Rule(['kahve', 'kafe', 'cafe', 'çay'], Icons.local_cafe),
  _Rule(['fırın', 'ekmek', 'pastane', 'simit'], Icons.bakery_dining),
  _Rule(['tatlı', 'dondurma', 'çikolata'], Icons.icecream),
  _Rule(['kasap', 'et', 'tavuk', 'balık'], Icons.kebab_dining),
  _Rule(['alkol', 'bira', 'şarap', 'rakı', 'bar', 'pub'], Icons.sports_bar),
  _Rule(['bisiklet', 'scooter', 'martı'], Icons.electric_scooter),
  _Rule(['taksi', 'taxi'], Icons.local_taxi),
  _Rule([
    'ulaşım',
    'otobüs',
    'metro',
    'marmaray',
    'istanbulkart',
    'dolmuş',
    'tren',
  ], Icons.directions_bus),
  _Rule([
    'benzin',
    'yakıt',
    'akaryakıt',
    'mazot',
    'dizel',
  ], Icons.local_gas_station),
  _Rule([
    'araba',
    'araç',
    'otopark',
    'oto',
    'muayene',
    'otoyol',
    'hgs',
  ], Icons.directions_car),
  _Rule(['mobilya', 'ev eşya', 'dekorasyon'], Icons.weekend),
  _Rule(['bahçe', 'bitki', 'fidan'], Icons.yard),
  _Rule(['kira', 'ev', 'aidat'], Icons.home),
  _Rule(['elektrik'], Icons.bolt),
  _Rule(['su'], Icons.water_drop),
  _Rule(['doğalgaz', 'doğal gaz', 'gaz'], Icons.local_fire_department),
  _Rule(['fatura'], Icons.receipt_long),
  _Rule(['internet', 'wifi', 'modem'], Icons.wifi),
  _Rule(['telefon', 'hat', 'gsm'], Icons.smartphone),
  _Rule([
    'sağlık',
    'eczane',
    'ilaç',
    'hastane',
    'doktor',
    'diş',
  ], Icons.local_hospital),
  _Rule(['yüzme', 'havuz'], Icons.pool),
  _Rule(['yoga', 'pilates', 'meditasyon'], Icons.self_improvement),
  _Rule(['maç', 'stadyum', 'kombine'], Icons.stadium),
  _Rule(['spor', 'gym', 'fitness', 'salon'], Icons.fitness_center),
  _Rule(['gözlük', 'optik', 'lens'], Icons.visibility),
  _Rule(['psikolog', 'terapi'], Icons.psychology_alt),
  _Rule(['giyim', 'kıyafet', 'ayakkabı', 'elbise'], Icons.checkroom),
  _Rule(['takı', 'aksesuar', 'saat', 'mücevher'], Icons.diamond),
  _Rule(['çamaşır', 'kuru temizleme', 'ütü'], Icons.local_laundry_service),
  _Rule(['kuaför', 'berber', 'bakım', 'kozmetik'], Icons.content_cut),
  _Rule(['eğitim', 'okul', 'kurs', 'ders'], Icons.school),
  _Rule(['kitap'], Icons.menu_book),
  _Rule(['kırtasiye', 'defter', 'kalem'], Icons.edit_note),
  _Rule(['müze', 'sergi'], Icons.museum),
  _Rule(['oyuncak'], Icons.toys),
  _Rule(['sinema', 'tiyatro', 'konser', 'eğlence'], Icons.theaters),
  _Rule(['oyun'], Icons.sports_esports),
  _Rule(['tatil', 'seyahat', 'uçak', 'otel', 'bilet'], Icons.flight),
  _Rule(['düğün', 'nişan', 'kına', 'parti'], Icons.celebration),
  _Rule(['doğum günü', 'pasta'], Icons.cake),
  _Rule(['çiçek'], Icons.local_florist),
  _Rule(['hediye'], Icons.card_giftcard),
  _Rule(['bahşiş'], Icons.room_service),
  _Rule(['kedi', 'köpek', 'mama', 'veteriner', 'evcil'], Icons.pets),
  _Rule(['bebek', 'çocuk', 'kreş', 'bakıcı'], Icons.child_care),
  _Rule(['alışveriş', 'shopping'], Icons.shopping_bag),
  _Rule(['sigara', 'tütün'], Icons.smoking_rooms),
  _Rule(['bağış'], Icons.volunteer_activism),
  _Rule(['harçlık', 'birikim', 'tasarruf', 'kumbara'], Icons.savings),
  _Rule(['vergi', 'harç'], Icons.account_balance),
  _Rule(['ceza', 'noter', 'avukat', 'dava'], Icons.gavel),
  _Rule(['kargo', 'posta', 'kurye'], Icons.local_shipping),
  _Rule(['sigorta'], Icons.shield),
  _Rule(['kredi', 'borç', 'taksit', 'kart'], Icons.credit_card),
  _Rule(['temizlik', 'deterjan'], Icons.cleaning_services),
  _Rule(['tamir', 'servis'], Icons.build),
  _Rule(['elektronik', 'bilgisayar'], Icons.devices),
  // Income
  _Rule(['maaş', 'ücret', 'maas'], Icons.payments),
  _Rule(['freelance', 'serbest', 'proje'], Icons.work),
  _Rule([
    'yatırım',
    'borsa',
    'hisse',
    'faiz',
    'temettü',
    'kripto',
  ], Icons.trending_up),
  _Rule(['prim', 'ikramiye', 'bonus'], Icons.emoji_events),
  _Rule(['satış', 'sattım', 'ikinci el'], Icons.sell),
  _Rule(['iade', 'geri ödeme', 'cashback'], Icons.replay),
  _Rule(['emekli'], Icons.elderly),
  _Rule(['burs'], Icons.school),
];

/// Everyday expense categories offered as one-tap suggestions.
const categoryPresets = [
  ('Market', 0xFF43A047),
  ('Yemek', 0xFFFB8C00),
  ('Kahve', 0xFF6D4C41),
  ('Ulaşım', 0xFF1E88E5),
  ('Akaryakıt', 0xFF546E7A),
  ('Kira', 0xFF3949AB),
  ('Fatura', 0xFF00897B),
  ('İnternet', 0xFF039BE5),
  ('Telefon', 0xFF5E35B1),
  ('Sağlık', 0xFFE53935),
  ('Giyim', 0xFFD81B60),
  ('Kişisel bakım', 0xFFF06292),
  ('Eğlence', 0xFF8E24AA),
  ('Eğitim', 0xFF3F51B5),
  ('Spor', 0xFF7CB342),
  ('Seyahat', 0xFF00ACC1),
  ('Hediye', 0xFFF4511E),
  ('Evcil hayvan', 0xFF8D6E63),
  ('Çocuk', 0xFFFFB300),
  ('Elektronik', 0xFF455A64),
  ('Mobilya', 0xFFA1887F),
  ('Kredi kartı', 0xFF5C6BC0),
  ('Sigorta', 0xFF26A69A),
  ('Vergi', 0xFF757575),
  ('Bağış', 0xFFEC407A),
];

/// Income categories offered as one-tap suggestions.
const incomePresets = [
  ('Maaş', 0xFF43A047),
  ('Freelance', 0xFF1E88E5),
  ('Prim', 0xFFFFB300),
  ('Yatırım', 0xFF00897B),
  ('Kira geliri', 0xFF6D4C41),
  ('Satış', 0xFFFB8C00),
  ('İade', 0xFF546E7A),
  ('Harçlık', 0xFF8E24AA),
  ('Burs', 0xFF3949AB),
  ('Emekli maaşı', 0xFF757575),
];

/// Services offered as one-tap categories when adding an entry.
const subscriptionPresets = [
  ('YouTube Premium', 0xFFFF0000),
  ('Spotify', 0xFF1DB954),
  ('Claude', 0xFFD97757),
  ('ChatGPT', 0xFF10A37F),
  ('Netflix', 0xFFE50914),
  ('Disney+', 0xFF113CCF),
  ('Amazon Prime', 0xFF00A8E1),
  ('iCloud', 0xFF3693F3),
  ('Apple Music', 0xFFFA243C),
  ('Exxen', 0xFFFFC400),
  ('Xbox Game Pass', 0xFF107C10),
  ('PlayStation Plus', 0xFF003791),
  ('Apple TV+', 0xFF000000),
  ('BluTV', 0xFF0091FF),
  ('Gemini', 0xFF4285F4),
  ('Google One', 0xFF4285F4),
  ('Duolingo', 0xFF58CC02),
  ('Turkcell', 0xFFFFC900),
  ('Vodafone', 0xFFE60000),
];

// Dart lowercases "İ" to "i̇"; fold every i form to a plain "i".
String _fold(String s) =>
    s.replaceAll(RegExp('[İIı]'), 'i').toLowerCase().replaceAll('̇', '');

final _cache = <String, CategoryStyle?>{};

/// Icon for [category] by its name; null when nothing matches.
CategoryStyle? categoryStyle(String category) =>
    _cache.putIfAbsent(category, () {
      final name = _fold(category.trim());
      if (name.isEmpty) return null;
      final words = name.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true));
      for (final rule in _rules) {
        for (final k in rule.keywords) {
          final key = _fold(k);
          final hit = key.contains(' ')
              ? name.contains(key)
              : words.any(
                  (w) => w == key || (key.length >= 4 && w.startsWith(key)),
                );
          if (hit) return (icon: rule.icon, brandColor: rule.brand);
        }
      }
      return null;
    });
