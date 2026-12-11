import '../models/expense.dart';

/// Spending and income of one calendar month.
class MonthTotals {
  final DateTime month;
  final double spent;
  final double income;

  const MonthTotals(this.month, {this.spent = 0, this.income = 0});
}

/// Totals of the [count] months ending with [last], oldest first.
/// Months without entries are included with zeros.
List<MonthTotals> monthlyTrend(
  Iterable<Expense> entries,
  DateTime last,
  int count,
) {
  final spent = <DateTime, double>{};
  final income = <DateTime, double>{};
  for (final e in entries) {
    final key = DateTime(e.date.year, e.date.month);
    final map = e.isIncome ? income : spent;
    map[key] = (map[key] ?? 0) + e.amount;
  }
  return [
    for (var i = count - 1; i >= 0; i--)
      if (DateTime(last.year, last.month - i) case final m)
        MonthTotals(m, spent: spent[m] ?? 0, income: income[m] ?? 0),
  ];
}

/// Daily spending pace of a month and, while it is running, a projection
/// of its total at month end.
class MonthPace {
  final double dailyAverage;

  /// Null for finished months.
  final double? projection;
  final int daysCounted;

  const MonthPace(this.dailyAverage, this.projection, this.daysCounted);
}

/// Pace of [spending] (the month's spending entries). Null for months that
/// have not started yet. For the running month the average uses entries up
/// to today, and the projection assumes the rest of the month goes at that
/// pace; entries already dated later in the month keep it from going lower.
MonthPace? monthPace(Iterable<Expense> spending, DateTime month, DateTime now) {
  final start = DateTime(month.year, month.month);
  final days = DateTime(month.year, month.month + 1, 0).day;
  final today = DateTime(now.year, now.month, now.day);
  if (today.isBefore(start)) return null;
  final total = spending.fold<double>(0, (sum, e) => sum + e.amount);
  final running = today.year == month.year && today.month == month.month;
  if (!running) return MonthPace(total / days, null, days);
  final toDate = spending
      .where((e) => e.date.day <= today.day)
      .fold<double>(0, (sum, e) => sum + e.amount);
  final daily = toDate / today.day;
  final projection = daily * days;
  return MonthPace(daily, projection > total ? projection : total, today.day);
}
