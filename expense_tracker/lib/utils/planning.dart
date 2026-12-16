import '../models/expense.dart';
import '../models/recurring.dart';

/// Where a month stands against its income and budget.
class MonthPlan {
  /// The larger of the expected and the actual income.
  final double income;
  final double spent;

  /// Monthly budget; null when not set.
  final double? budget;

  /// Days left in the month, today included; 0 for past months.
  final int daysLeft;

  const MonthPlan({
    required this.income,
    required this.spent,
    required this.budget,
    required this.daysLeft,
  });

  /// What may still be spent: up to the budget, or else up to the income.
  /// Null when neither is known.
  double? get remaining {
    final limit = budget ?? (income > 0 ? income : null);
    return limit == null ? null : limit - spent;
  }

  /// [remaining] spread over the days left; null when there is nothing to
  /// spread.
  double? get dailyAllowance {
    final left = remaining;
    if (left == null || daysLeft == 0) return null;
    return left > 0 ? left / daysLeft : 0;
  }

  /// Income minus the budget (or, without one, minus what was spent).
  double? get plannedSavings => income > 0 ? income - (budget ?? spent) : null;
}

MonthPlan monthPlan({
  required Iterable<Expense> entries,
  required DateTime month,
  required DateTime now,
  double? expectedIncome,
  double? budget,
}) {
  var spent = 0.0;
  var income = 0.0;
  for (final e in entries) {
    if (e.date.year != month.year || e.date.month != month.month) continue;
    if (e.isIncome) {
      income += e.amount;
    } else {
      spent += e.amount;
    }
  }
  final days = DateTime(month.year, month.month + 1, 0).day;
  final today = DateTime(now.year, now.month, now.day);
  final start = DateTime(month.year, month.month);
  final int daysLeft;
  if (today.isBefore(start)) {
    daysLeft = days;
  } else if (today.year == month.year && today.month == month.month) {
    daysLeft = days - today.day + 1;
  } else {
    daysLeft = 0;
  }
  final expected = expectedIncome ?? 0;
  return MonthPlan(
    income: expected > income ? expected : income,
    spent: spent,
    budget: budget,
    daysLeft: daysLeft,
  );
}

/// Entries the recurring [rules] will still add in [month], by date.
List<({RecurringRule rule, DateTime date})> upcomingRecurring(
  Iterable<RecurringRule> rules,
  DateTime month,
) {
  final result = <({RecurringRule rule, DateTime date})>[];
  for (final rule in rules) {
    final date = monthlyDate(month.year, month.month, rule.day);
    // Rules move past every date already added, so `next` is the first one
    // still to come.
    if (!date.isBefore(rule.next)) result.add((rule: rule, date: date));
  }
  result.sort((a, b) => a.date.compareTo(b.date));
  return result;
}

/// Share of [income] left after [spent]; null without income.
double? savingsRate(double income, double spent) =>
    income <= 0 ? null : (income - spent) / income;

/// Totals per category of [entries], largest first.
List<({String category, double amount, int color})> categoryTotals(
  Iterable<Expense> entries,
) {
  final totals = <String, double>{};
  final colors = <String, int>{};
  for (final e in entries) {
    totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    colors.putIfAbsent(e.category, () => e.color);
  }
  return [
    for (final MapEntry(:key, :value) in totals.entries)
      (category: key, amount: value, color: colors[key]!),
  ]..sort((a, b) => b.amount.compareTo(a.amount));
}

/// Expense total of each day of [month]; index 0 is the 1st.
List<double> dailySpending(Iterable<Expense> entries, DateTime month) {
  final days = List<double>.filled(
    DateTime(month.year, month.month + 1, 0).day,
    0,
  );
  for (final e in entries) {
    if (e.isIncome) continue;
    if (e.date.year != month.year || e.date.month != month.month) continue;
    days[e.date.day - 1] += e.amount;
  }
  return days;
}

/// Weekday column (0 = Monday) of the 1st of [month].
int firstWeekdayOffset(DateTime month) =>
    DateTime(month.year, month.month).weekday - 1;

/// [days] summed per Monday-to-Sunday calendar row of [month]; the first and
/// last rows hold only the days that fall inside the month.
List<double> weeklySpending(List<double> days, DateTime month) {
  final offset = firstWeekdayOffset(month);
  final weeks = List<double>.filled((offset + days.length + 6) ~/ 7, 0);
  for (var i = 0; i < days.length; i++) {
    weeks[(offset + i) ~/ 7] += days[i];
  }
  return weeks;
}
