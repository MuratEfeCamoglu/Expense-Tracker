import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');

/// ₺1.426,06
String formatMoney(double amount) => _money.format(amount);

/// Accepts both "42,50" and "42.50"; also tolerates "1.234,50".
double? parseAmount(String text) {
  var t = text.trim().replaceAll(' ', '');
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return double.tryParse(t);
}
