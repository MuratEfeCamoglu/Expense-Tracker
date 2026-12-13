import 'dart:convert';

import '../models/expense.dart';
import '../models/recurring.dart';
import '../models/savings_goal.dart';

/// Contents of a backup file: every entry plus the budget settings.
class Backup {
  final List<Expense> expenses;
  final double? monthlyBudget;
  final Map<String, double> categoryBudgets;
  final List<RecurringRule> recurring;
  final List<SavingsGoal> savingsGoals;

  const Backup({
    required this.expenses,
    this.monthlyBudget,
    this.categoryBudgets = const {},
    this.recurring = const [],
    this.savingsGoals = const [],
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
      'recurring': [for (final r in backup.recurring) r.toJson()],
      'savingsGoals': [for (final g in backup.savingsGoals) g.toJson()],
      // Ids are left out; restoring assigns fresh ones.
      'entries': [
        for (final e in backup.expenses)
          {
            'category': e.category,
            'amount': e.amount,
            'date': e.date.toIso8601String(),
            'color': e.color,
            'isIncome': e.isIncome,
            if (e.isForeign) 'currency': e.currency,
            if (e.isForeign) 'originalAmount': e.originalAmount,
            // Receipt photos stay on the device and are not backed up.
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
      // Missing in backups made before recurring entries existed.
      recurring: [
        for (final r in json['recurring'] as List? ?? [])
          RecurringRule.fromJson(r as Map<String, dynamic>),
      ],
      // Missing in backups made before savings goals existed.
      savingsGoals: [
        for (final g in json['savingsGoals'] as List? ?? [])
          SavingsGoal.fromJson(g as Map<String, dynamic>),
      ],
      expenses: [
        for (final e in json['entries'] as List)
          Expense(
            category: e['category'] as String,
            amount: (e['amount'] as num).toDouble(),
            date: DateTime.parse(e['date'] as String),
            color: e['color'] as int,
            isIncome: e['isIncome'] as bool? ?? false,
            currency: e['currency'] as String? ?? 'TRY',
            originalAmount: (e['originalAmount'] as num?)?.toDouble(),
          ),
      ],
    );
  } catch (_) {
    throw const FormatException('Geçerli bir yedek dosyası değil');
  }
}
