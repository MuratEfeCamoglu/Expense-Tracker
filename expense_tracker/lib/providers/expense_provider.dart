import 'package:flutter/material.dart';
import '../database/expense_database.dart';
import '../models/expense.dart';

class ExpenseProvider with ChangeNotifier {
  List<Expense> _expenses = [];
  bool _isLoading = false;

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();

    _expenses = await ExpenseDatabase.instance.readAllExpenses();

    _isLoading = false;
    notifyListeners();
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

  // Get expenses for a specific month (0-11 for Jan-Dec)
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

  // Get data for the chart (last 6 months or current year)
  Map<int, double> getMonthlyTotals(int year) {
    Map<int, double> totals = {};
    for (int i = 1; i <= 12; i++) {
      totals[i] = getTotalForMonth(i, year);
    }
    return totals;
  }
}
