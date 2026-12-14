import 'dart:ui' show FontFeature;

import 'package:intl/intl.dart';

/// Digits of equal width, so amounts line up and counting text stays still.
const tabularFigures = [FontFeature.tabularFigures()];

final _money = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');

/// ₺1.426,06
String formatMoney(double amount) => _money.format(amount);

/// Accepts both "42,50" and "42.50"; also tolerates "1.234,50".
double? parseAmount(String text) {
  var t = text.trim().replaceAll(' ', '');
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return double.tryParse(t);
}

/// Turkish upper case: "i" becomes "İ", which [String.toUpperCase] misses.
String upperTr(String s) => s.replaceAll('i', 'İ').toUpperCase();

/// Currencies an entry can be paid in; amounts are converted to ₺.
const currencySymbols = {'TRY': '₺', 'USD': '\$', 'EUR': '€'};

/// \$20,00 / €15,50 / ₺42,00
String formatCurrency(double amount, String currency) => NumberFormat.currency(
  locale: 'tr_TR',
  symbol: currencySymbols[currency] ?? currency,
).format(amount);
