import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/expense_database.dart';
import '../models/expense.dart';
import '../utils/format.dart';

class ExpenseProvider with ChangeNotifier {
  List<Expense> _expenses = [];
  bool _isLoading = false;
  ThemeMode _themeMode = ThemeMode.system;
  DateTime _selectedDate = DateTime.now();
  double? _monthlyBudget;

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  ThemeMode get themeMode => _themeMode;
  DateTime get selectedDate => _selectedDate;

  /// Spending limit applied to every month; null when not set.
  double? get monthlyBudget => _monthlyBudget;

  ExpenseProvider() {
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode');
    if (isDark != null) {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    }
    _monthlyBudget = prefs.getDouble('monthlyBudget');
    notifyListeners();
  }

  /// Pass null to remove the budget.
  Future<void> setMonthlyBudget(double? budget) async {
    _monthlyBudget = budget;
    final prefs = await SharedPreferences.getInstance();
    if (budget == null) {
      await prefs.remove('monthlyBudget');
    } else {
      await prefs.setDouble('monthlyBudget', budget);
    }
    notifyListeners();
  }

  Future<void> toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDark);
    notifyListeners();
  }

  void updateSelectedMonth(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();

    try {
      _expenses = await ExpenseDatabase.instance.readAllExpenses();
      debugPrint('Loaded ${_expenses.length} expenses');
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading expenses: $e');
      _expenses = []; // Fallback to empty list or handle error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get expenses for the selected month
  List<Expense> get currentMonthExpenses {
    return _expenses
        .where(
          (e) =>
              e.date.month == _selectedDate.month &&
              e.date.year == _selectedDate.year,
        )
        .toList();
  }

  Future<void> addExpense(Expense expense) async {
    await ExpenseDatabase.instance.create(expense);
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    await ExpenseDatabase.instance.delete(id);
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) async {
    await ExpenseDatabase.instance.update(expense);
    await loadExpenses();
  }

  /// Distinct category names mapped to their most recently used color.
  /// Relies on _expenses being ordered newest first (see readAllExpenses).
  Map<String, int> get knownCategories {
    final categories = <String, int>{};
    for (final e in _expenses) {
      categories.putIfAbsent(e.category, () => e.color);
    }
    return categories;
  }

  // Get expenses for a specific month (1-12 for Jan-Dec)
  List<Expense> getExpensesByMonth(int month, int year) {
    return _expenses
        .where((e) => e.date.month == month && e.date.year == year)
        .toList();
  }

  // Calculate total for a specific month
  double getTotalForMonth(int month, int year) {
    var monthlyExpenses = getExpensesByMonth(month, year);
    return monthlyExpenses.fold(0, (sum, item) => sum + item.amount);
  }

  // Get broken down data for the chart (grouped by color per month)
  Map<int, List<Map<String, dynamic>>> getMonthlyChartSegments(int year) {
    Map<int, List<Map<String, dynamic>>> segments = {};

    for (int month = 1; month <= 12; month++) {
      final monthlyExpenses = getExpensesByMonth(month, year);

      // Group by color
      final Map<int, double> colorTotals = {};
      for (var expense in monthlyExpenses) {
        final color = expense.color;
        colorTotals[color] = (colorTotals[color] ?? 0) + expense.amount;
      }

      // Convert to list of segments
      segments[month] = colorTotals.entries
          .map((entry) => {'color': entry.key, 'amount': entry.value})
          .toList();
    }
    return segments;
  }

  // Get data for the chart (last 6 months or current year)
  Map<int, double> getMonthlyTotals(int year) {
    Map<int, double> totals = {};
    for (int i = 1; i <= 12; i++) {
      totals[i] = getTotalForMonth(i, year);
    }
    return totals;
  }
}

/// Case- and dotted/dotless-i-insensitive match on category name or amount.
List<Expense> searchExpenses(List<Expense> all, String query) {
  final q = _fold(query.trim());
  if (q.isEmpty) return [];
  return all
      .where(
        (e) =>
            _fold(e.category).contains(q) ||
            formatMoney(e.amount).contains(query.trim()),
      )
      .toList();
}

// Dart lowercases "İ" to "i̇" (with a combining dot), so fold all i forms.
String _fold(String s) => s.replaceAll(RegExp('[İIı]'), 'i').toLowerCase();
