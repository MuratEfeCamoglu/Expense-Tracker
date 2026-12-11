import 'expense.dart';

/// An entry that is added automatically on the same day every month.
class RecurringRule {
  final String id;
  final String category;
  final double amount;
  final int color;
  final bool isIncome;

  /// Day of month (1-31); clamped to the month's length.
  final int day;

  /// Date of the next entry to add.
  final DateTime next;

  const RecurringRule({
    required this.id,
    required this.category,
    required this.amount,
    required this.color,
    required this.isIncome,
    required this.day,
    required this.next,
  });

  /// Repeats [entry] every month, starting the month after it.
  factory RecurringRule.from(Expense entry, {required String id}) =>
      RecurringRule(
        id: id,
        category: entry.category,
        amount: entry.amount,
        color: entry.color,
        isIncome: entry.isIncome,
        day: entry.date.day,
        next: monthlyDate(
          entry.date.year,
          entry.date.month + 1,
          entry.date.day,
        ),
      );

  RecurringRule withNext(DateTime next) => RecurringRule(
    id: id,
    category: category,
    amount: amount,
    color: color,
    isIncome: isIncome,
    day: day,
    next: next,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'amount': amount,
    'color': color,
    'isIncome': isIncome,
    'day': day,
    'next': next.toIso8601String(),
  };

  factory RecurringRule.fromJson(Map<String, dynamic> json) => RecurringRule(
    id: json['id'] as String,
    category: json['category'] as String,
    amount: (json['amount'] as num).toDouble(),
    color: json['color'] as int,
    isIncome: json['isIncome'] as bool? ?? false,
    day: json['day'] as int,
    next: DateTime.parse(json['next'] as String),
  );
}

/// [day] of the given month, or its last day when the month is shorter.
/// [month] may overflow past 12.
DateTime monthlyDate(int year, int month, int day) {
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day < lastDay ? day : lastDay);
}

/// Entries of [rule] due on or before [now], and the rule moved past them.
(List<Expense>, RecurringRule) dueEntries(RecurringRule rule, DateTime now) {
  final entries = <Expense>[];
  var next = rule.next;
  while (!next.isAfter(now)) {
    entries.add(
      Expense(
        category: rule.category,
        amount: rule.amount,
        date: next,
        color: rule.color,
        isIncome: rule.isIncome,
      ),
    );
    next = monthlyDate(next.year, next.month + 1, rule.day);
  }
  return (entries, rule.withNext(next));
}
