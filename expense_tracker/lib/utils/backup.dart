import 'dart:convert';

import '../models/expense.dart';

/// Contents of a backup file: every entry plus the budget settings.
class Backup {
  final List<Expense> expenses;
  final double? monthlyBudget;
  final Map<String, double> categoryBudgets;

  const Backup({
    required this.expenses,
    this.monthlyBudget,
    this.categoryBudgets = const {},
  });
}

const _format = 'expense_tracker_backup';

String backupToJson(Backup backup, {DateTime? createdAt}) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': _format,
      'version': 1,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'monthlyBudget': backup.monthlyBudget,
      'categoryBudgets': backup.categoryBudgets,
      // Ids are left out; restoring assigns fresh ones.
      'entries': [
        for (final e in backup.expenses)
          {
            'category': e.category,
            'amount': e.amount,
            'date': e.date.toIso8601String(),
            'color': e.color,
            'isIncome': e.isIncome,
          },
      ],
    });

/// Throws [FormatException] when [text] is not a backup made by this app.
Backup parseBackup(String text) {
  try {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['format'] != _format) throw const FormatException();
    return Backup(
      monthlyBudget: (json['monthlyBudget'] as num?)?.toDouble(),
      categoryBudgets: (json['categoryBudgets'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, (v as num).toDouble())),
      expenses: [
        for (final e in json['entries'] as List)
          Expense(
            category: e['category'] as String,
            amount: (e['amount'] as num).toDouble(),
            date: DateTime.parse(e['date'] as String),
            color: e['color'] as int,
            isIncome: e['isIncome'] as bool? ?? false,
          ),
      ],
    );
  } catch (_) {
    throw const FormatException('Geçerli bir yedek dosyası değil');
  }
}
