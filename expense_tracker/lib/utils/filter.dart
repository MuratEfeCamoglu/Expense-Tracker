import '../models/expense.dart';

/// Search filters; every unset field matches all entries.
class ExpenseFilter {
  /// Inclusive day range; times of day are ignored.
  final DateTime? from;
  final DateTime? to;
  final Set<String> categories;
  final double? minAmount;
  final double? maxAmount;

  const ExpenseFilter({
    this.from,
    this.to,
    this.categories = const {},
    this.minAmount,
    this.maxAmount,
  });

  bool get isEmpty =>
      from == null &&
      to == null &&
      categories.isEmpty &&
      minAmount == null &&
      maxAmount == null;

  /// Number of filter groups in use (date, category, amount).
  int get activeCount =>
      (from != null || to != null ? 1 : 0) +
      (categories.isNotEmpty ? 1 : 0) +
      (minAmount != null || maxAmount != null ? 1 : 0);

  bool matches(Expense e) {
    final day = DateTime(e.date.year, e.date.month, e.date.day);
    if (from case final f?
        when day.isBefore(DateTime(f.year, f.month, f.day))) {
      return false;
    }
    if (to case final t? when day.isAfter(DateTime(t.year, t.month, t.day))) {
      return false;
    }
    if (categories.isNotEmpty && !categories.contains(e.category)) {
      return false;
    }
    if (minAmount case final min? when e.amount < min) return false;
    if (maxAmount case final max? when e.amount > max) return false;
    return true;
  }
}

List<Expense> filterExpenses(Iterable<Expense> all, ExpenseFilter filter) =>
    filter.isEmpty ? all.toList() : all.where(filter.matches).toList();
