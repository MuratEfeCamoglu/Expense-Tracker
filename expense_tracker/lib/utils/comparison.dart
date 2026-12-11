import '../models/expense.dart';
import 'format.dart';

/// Spending change from [previous] to [current], e.g. "▲ %12 · +₺1.234,00".
/// Null when there was no earlier spending to compare with.
String? spendingChange(double current, double previous) {
  if (previous <= 0) return null;
  final diff = current - previous;
  if (diff.abs() < 0.005) return 'Değişmedi';
  final pct = (diff.abs() / previous * 100).round();
  final sign = diff > 0 ? '+' : '−';
  return '${diff > 0 ? '▲' : '▼'} %$pct · $sign${formatMoney(diff.abs())}';
}

/// Sums amounts per category name.
Map<String, double> totalsByCategory(Iterable<Expense> expenses) {
  final totals = <String, double>{};
  for (final e in expenses) {
    totals[e.category] = (totals[e.category] ?? 0) + e.amount;
  }
  return totals;
}
