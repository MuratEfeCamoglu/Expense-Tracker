import 'package:intl/intl.dart';
import '../models/expense.dart';

/// Semicolon-separated with comma decimals, the format Turkish-locale
/// Excel/Sheets opens directly. Starts with a BOM so "ş", "ğ" etc. survive.
String expensesToCsv(List<Expense> expenses) {
  final date = DateFormat('yyyy-MM-dd');
  final rows = [
    ['Tarih', 'Tür', 'Kategori', 'Tutar', 'Renk', 'Döviz tutarı', 'Döviz'],
    for (final e in [...expenses]..sort((a, b) => a.date.compareTo(b.date)))
      [
        date.format(e.date),
        e.isIncome ? 'Gelir' : 'Gider',
        e.category,
        e.amount.toStringAsFixed(2).replaceAll('.', ','),
        '#${(e.color & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
        if (e.isForeign) ...[
          e.originalAmount!.toStringAsFixed(2).replaceAll('.', ','),
          e.currency,
        ] else ...[
          '',
          '',
        ],
      ],
  ];
  return '﻿${rows.map((r) => r.map(_field).join(';')).join('\r\n')}\r\n';
}

String _field(String value) {
  // Leading = + - @ would run as a formula in spreadsheets.
  if (RegExp(r'^[=+\-@]').hasMatch(value)) value = "'$value";
  if (RegExp(r'[;"\r\n]').hasMatch(value)) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
