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
  _Rule(['youtube', 'yt premium'], Icons.smart_display_rounded, 0xFFFF0000),
  _Rule(['spotify'], Icons.graphic_eq_rounded, 0xFF1DB954),
  _Rule(['netflix'], Icons.movie_filter_rounded, 0xFFE50914),
  _Rule(['disney'], Icons.auto_awesome_motion_rounded, 0xFF113CCF),
  _Rule(
    ['prime video', 'amazon prime', 'prime'],
    Icons.live_tv_rounded,
    0xFF00A8E1,
  ),
  _Rule(['apple music'], Icons.music_note_rounded, 0xFFFA243C),
  _Rule(['apple tv'], Icons.tv_rounded, 0xFF000000),
  _Rule(['deezer'], Icons.equalizer_rounded, 0xFFA238FF),
  _Rule(['exxen'], Icons.live_tv_rounded, 0xFFFFC400),
  _Rule(['blutv', 'blu tv'], Icons.live_tv_rounded, 0xFF0091FF),
  _Rule(['gain'], Icons.live_tv_rounded, 0xFF6E3BF5),
  _Rule(['tabii'], Icons.live_tv_rounded, 0xFF00B4AA),
  _Rule(['twitch'], Icons.videogame_asset_rounded, 0xFF9146FF),
  _Rule(['tidal'], Icons.graphic_eq_rounded, 0xFF000000),
  _Rule(['audible', 'storytel'], Icons.headphones_rounded, 0xFFFF7800),
  _Rule(['tod', 'beinsports', 'bein'], Icons.sports_soccer_rounded, 0xFF5A2D82),
  _Rule(['mubi'], Icons.theaters_rounded, 0xFF001489),
  _Rule(['hbo', 'max'], Icons.live_tv_rounded, 0xFF002BE7),
  // AI and software
  _Rule(['claude', 'anthropic'], Icons.auto_awesome_rounded, 0xFFD97757),
  _Rule(['chatgpt', 'openai', 'gpt'], Icons.psychology_rounded, 0xFF10A37F),
  _Rule(['gemini'], Icons.auto_awesome_rounded, 0xFF4285F4),
  _Rule(['copilot', 'github'], Icons.code_rounded, 0xFF24292F),
  _Rule(['cursor'], Icons.terminal_rounded, 0xFF000000),
  _Rule(['midjourney'], Icons.brush_rounded, 0xFF000000),
  _Rule(['notion'], Icons.description_rounded, 0xFF000000),
  _Rule(['figma'], Icons.design_services_rounded, 0xFFA259FF),
  _Rule(['adobe', 'photoshop', 'lightroom'], Icons.brush_rounded, 0xFFFA0F00),
  _Rule(['canva'], Icons.palette_rounded, 0xFF00C4CC),
  _Rule(
    ['office', 'microsoft', 'onedrive'],
    Icons.grid_view_rounded,
    0xFFD83B01,
  ),
  _Rule(['icloud'], Icons.cloud_rounded, 0xFF3693F3),
  _Rule(['google one', 'google drive'], Icons.cloud_rounded, 0xFF4285F4),
  _Rule(['dropbox'], Icons.cloud_queue_rounded, 0xFF0061FF),
  _Rule(['duolingo'], Icons.translate_rounded, 0xFF58CC02),
  _Rule(['linkedin'], Icons.work_rounded, 0xFF0A66C2),
  // Games
  _Rule(
    ['playstation', 'ps plus', 'psn'],
    Icons.sports_esports_rounded,
    0xFF003791,
  ),
  _Rule(['xbox', 'game pass'], Icons.sports_esports_rounded, 0xFF107C10),
  _Rule(['steam'], Icons.sports_esports_rounded, 0xFF1B2838),
  _Rule(['nintendo'], Icons.sports_esports_rounded, 0xFFE60012),
  // Phone and internet
  _Rule(['turkcell'], Icons.smartphone_rounded, 0xFFFFC900),
  _Rule(['vodafone'], Icons.smartphone_rounded, 0xFFE60000),
  _Rule(
    ['türk telekom', 'turk telekom', 'telekom'],
    Icons.smartphone_rounded,
    0xFF00A7E1,
  ),
  _Rule(['superonline'], Icons.wifi_rounded, 0xFFFFC900),
  // Shopping and delivery
  _Rule(['trendyol'], Icons.shopping_bag_rounded, 0xFFF27A1A),
  _Rule(['hepsiburada'], Icons.shopping_bag_rounded, 0xFFFF6000),
  _Rule(['amazon'], Icons.shopping_bag_rounded, 0xFFFF9900),
  _Rule(['yemeksepeti'], Icons.delivery_dining_rounded, 0xFFFA0050),
  _Rule(['getir'], Icons.delivery_dining_rounded, 0xFF5D3EBC),
  _Rule(
    ['trendyol go', 'migros hemen'],
    Icons.delivery_dining_rounded,
    0xFFF27A1A,
  ),
  _Rule(['n11'], Icons.shopping_bag_rounded, 0xFF6F2C91),
  _Rule(['ikea'], Icons.weekend_rounded, 0xFF0058A3),
  _Rule(['starbucks'], Icons.local_cafe_rounded, 0xFF00704A),
  _Rule(['uber'], Icons.local_taxi_rounded, 0xFF000000),
  // Generic spending
  _Rule(['kira geliri'], Icons.home_work_rounded),
  _Rule(['abonelik', 'üyelik', 'subscription'], Icons.subscriptions_rounded),
  _Rule([
    'market',
    'migros',
    'bim',
    'a101',
    'şok',
    'carrefour',
    'manav',
    'bakkal',
  ], Icons.shopping_cart_rounded),
  _Rule([
    'yemek',
    'restoran',
    'lokanta',
    'öğle',
    'akşam',
    'burger',
    'pizza',
    'döner',
  ], Icons.restaurant_rounded),
  _Rule(['kahve', 'kafe', 'cafe', 'çay'], Icons.local_cafe_rounded),
  _Rule(['fırın', 'ekmek', 'pastane', 'simit'], Icons.bakery_dining_rounded),
  _Rule(['tatlı', 'dondurma', 'çikolata'], Icons.icecream_rounded),
  _Rule(['kasap', 'et', 'tavuk', 'balık'], Icons.kebab_dining_rounded),
  _Rule([
    'alkol',
    'bira',
    'şarap',
    'rakı',
    'bar',
    'pub',
  ], Icons.sports_bar_rounded),
  _Rule(['bisiklet', 'scooter', 'martı'], Icons.electric_scooter_rounded),
  _Rule(['taksi', 'taxi'], Icons.local_taxi_rounded),
  _Rule([
    'ulaşım',
    'otobüs',
    'metro',
    'marmaray',
    'istanbulkart',
    'dolmuş',
    'tren',
  ], Icons.directions_bus_rounded),
  _Rule([
    'benzin',
    'yakıt',
    'akaryakıt',
    'mazot',
    'dizel',
  ], Icons.local_gas_station_rounded),
  _Rule([
    'araba',
    'araç',
    'otopark',
    'oto',
    'muayene',
    'otoyol',
    'hgs',
  ], Icons.directions_car_rounded),
  _Rule(['mobilya', 'ev eşya', 'dekorasyon'], Icons.weekend_rounded),
  _Rule(['bahçe', 'bitki', 'fidan'], Icons.yard_rounded),
  _Rule(['kira', 'ev', 'aidat'], Icons.home_rounded),
  _Rule(['elektrik'], Icons.bolt_rounded),
  _Rule(['su'], Icons.water_drop_rounded),
  _Rule(['doğalgaz', 'doğal gaz', 'gaz'], Icons.local_fire_department_rounded),
  _Rule(['fatura'], Icons.receipt_long_rounded),
  _Rule(['internet', 'wifi', 'modem'], Icons.wifi_rounded),
  _Rule(['telefon', 'hat', 'gsm'], Icons.smartphone_rounded),
  _Rule([
    'sağlık',
    'eczane',
    'ilaç',
    'hastane',
    'doktor',
    'diş',
  ], Icons.local_hospital_rounded),
  _Rule(['yüzme', 'havuz'], Icons.pool_rounded),
  _Rule(['yoga', 'pilates', 'meditasyon'], Icons.self_improvement_rounded),
  _Rule(['maç', 'stadyum', 'kombine'], Icons.stadium_rounded),
  _Rule(['spor', 'gym', 'fitness', 'salon'], Icons.fitness_center_rounded),
  _Rule(['gözlük', 'optik', 'lens'], Icons.visibility_rounded),
  _Rule(['psikolog', 'terapi'], Icons.psychology_alt_rounded),
  _Rule(['giyim', 'kıyafet', 'ayakkabı', 'elbise'], Icons.checkroom_rounded),
  _Rule(['takı', 'aksesuar', 'saat', 'mücevher'], Icons.diamond_rounded),
  _Rule([
    'çamaşır',
    'kuru temizleme',
    'ütü',
  ], Icons.local_laundry_service_rounded),
  _Rule(['kuaför', 'berber', 'bakım', 'kozmetik'], Icons.content_cut_rounded),
  _Rule(['eğitim', 'okul', 'kurs', 'ders'], Icons.school_rounded),
  _Rule(['kitap'], Icons.menu_book_rounded),
  _Rule(['kırtasiye', 'defter', 'kalem'], Icons.edit_note_rounded),
  _Rule(['müze', 'sergi'], Icons.museum_rounded),
  _Rule(['oyuncak'], Icons.toys_rounded),
  _Rule(['sinema', 'tiyatro', 'konser', 'eğlence'], Icons.theaters_rounded),
  _Rule(['oyun'], Icons.sports_esports_rounded),
  _Rule(['tatil', 'seyahat', 'uçak', 'otel', 'bilet'], Icons.flight_rounded),
  _Rule(['düğün', 'nişan', 'kına', 'parti'], Icons.celebration_rounded),
  _Rule(['doğum günü', 'pasta'], Icons.cake_rounded),
  _Rule(['çiçek'], Icons.local_florist_rounded),
  _Rule(['hediye'], Icons.card_giftcard_rounded),
  _Rule(['bahşiş'], Icons.room_service_rounded),
  _Rule(['kedi', 'köpek', 'mama', 'veteriner', 'evcil'], Icons.pets_rounded),
  _Rule(['bebek', 'çocuk', 'kreş', 'bakıcı'], Icons.child_care_rounded),
  _Rule(['alışveriş', 'shopping'], Icons.shopping_bag_rounded),
  _Rule(['sigara', 'tütün'], Icons.smoking_rooms_rounded),
  _Rule(['bağış'], Icons.volunteer_activism_rounded),
  _Rule(['harçlık', 'birikim', 'tasarruf', 'kumbara'], Icons.savings_rounded),
  _Rule(['vergi', 'harç'], Icons.account_balance_rounded),
  _Rule(['ceza', 'noter', 'avukat', 'dava'], Icons.gavel_rounded),
  _Rule(['kargo', 'posta', 'kurye'], Icons.local_shipping_rounded),
  _Rule(['sigorta'], Icons.shield_rounded),
  _Rule(['kredi', 'borç', 'taksit', 'kart'], Icons.credit_card_rounded),
  _Rule(['temizlik', 'deterjan'], Icons.cleaning_services_rounded),
  _Rule(['tamir', 'servis'], Icons.build_rounded),
  _Rule(['elektronik', 'bilgisayar'], Icons.devices_rounded),
  // Income
  _Rule(['maaş', 'ücret', 'maas'], Icons.payments_rounded),
  _Rule(['freelance', 'serbest', 'proje'], Icons.work_rounded),
  _Rule([
    'yatırım',
    'borsa',
    'hisse',
    'faiz',
    'temettü',
    'kripto',
  ], Icons.trending_up_rounded),
  _Rule(['prim', 'ikramiye', 'bonus'], Icons.emoji_events_rounded),
  _Rule(['satış', 'sattım', 'ikinci el'], Icons.sell_rounded),
  _Rule(['iade', 'geri ödeme', 'cashback'], Icons.replay_rounded),
  _Rule(['emekli'], Icons.elderly_rounded),
  _Rule(['burs'], Icons.school_rounded),
];

/// Category colours: one lightness and saturation across hues, so any mix
/// of categories sits together calmly.
const categoryPalette = [
  0xFF5FA777, // sage
  0xFF3E9C9C, // teal
  0xFF4A90C9, // sky
  0xFF5E6AD2, // indigo
  0xFF8B6BD1, // violet
  0xFFB05FA8, // plum
  0xFFD9668A, // rose
  0xFFE07A5F, // coral
  0xFFE0A84F, // amber
  0xFF9AA14A, // olive
  0xFF9C7A5B, // brown
  0xFF6B7A8F, // slate
];

/// Everyday expense categories offered as one-tap suggestions.
const categoryPresets = [
  ('Market', 0xFF5FA777),
  ('Yemek', 0xFFE07A5F),
  ('Kahve', 0xFF9C7A5B),
  ('Ulaşım', 0xFF4A90C9),
  ('Akaryakıt', 0xFF6B7A8F),
  ('Kira', 0xFF5E6AD2),
  ('Fatura', 0xFF3E9C9C),
  ('İnternet', 0xFF4A90C9),
  ('Telefon', 0xFF8B6BD1),
  ('Sağlık', 0xFFD9668A),
  ('Giyim', 0xFFB05FA8),
  ('Kişisel bakım', 0xFFD9668A),
  ('Eğlence', 0xFF8B6BD1),
  ('Eğitim', 0xFF5E6AD2),
  ('Spor', 0xFF9AA14A),
  ('Seyahat', 0xFF3E9C9C),
  ('Hediye', 0xFFE07A5F),
  ('Evcil hayvan', 0xFF9C7A5B),
  ('Çocuk', 0xFFE0A84F),
  ('Elektronik', 0xFF6B7A8F),
  ('Mobilya', 0xFF9C7A5B),
  ('Kredi kartı', 0xFF5E6AD2),
  ('Sigorta', 0xFF3E9C9C),
  ('Vergi', 0xFF6B7A8F),
  ('Bağış', 0xFFB05FA8),
];

/// Income categories offered as one-tap suggestions.
const incomePresets = [
  ('Maaş', 0xFF5FA777),
  ('Freelance', 0xFF4A90C9),
  ('Prim', 0xFFE0A84F),
  ('Yatırım', 0xFF3E9C9C),
  ('Kira geliri', 0xFF9C7A5B),
  ('Satış', 0xFFE07A5F),
  ('İade', 0xFF6B7A8F),
  ('Harçlık', 0xFF8B6BD1),
  ('Burs', 0xFF5E6AD2),
  ('Emekli maaşı', 0xFF9AA14A),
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
