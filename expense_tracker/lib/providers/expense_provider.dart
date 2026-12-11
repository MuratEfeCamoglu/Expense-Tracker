import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/expense_database.dart';
import '../models/expense.dart';
import '../models/recurring.dart';
import '../services/notification_service.dart';
import '../services/receipts.dart';
import '../utils/backup.dart';
import '../utils/budget_alert.dart';
import '../utils/format.dart';

class ExpenseProvider with ChangeNotifier {
  /// Null in tests and on platforms without notification support.
  final AppNotifier? notifier;

  /// All entries, income included, newest first.
  List<Expense> _expenses = [];
  bool _isLoading = false;
  ThemeMode _themeMode = ThemeMode.system;
  DateTime _selectedDate = DateTime.now();
  double? _monthlyBudget;
  Map<String, double> _categoryBudgets = {};
  final Map<String, double> _rates = {};
  bool _budgetAlertsEnabled = true;
  TimeOfDay? _reminderTime;
  List<RecurringRule> _recurring = [];
  bool _appLockEnabled = false;
  bool _prefsLoaded = false;

  /// All entries, income included.
  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  ThemeMode get themeMode => _themeMode;
  DateTime get selectedDate => _selectedDate;

  /// Spending limit applied to every month; null when not set.
  double? get monthlyBudget => _monthlyBudget;

  /// Per-category spending limits, keyed by category name.
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);

  bool get budgetAlertsEnabled => _budgetAlertsEnabled;

  /// Daily reminder time; null when the reminder is off.
  TimeOfDay? get reminderTime => _reminderTime;

  /// Ask for biometrics / device PIN at launch and on return to the app.
  bool get appLockEnabled => _appLockEnabled;

  /// False until saved preferences have been read.
  bool get prefsLoaded => _prefsLoaded;

  /// Monthly repeating entries, ordered by next date.
  List<RecurringRule> get recurringRules => List.unmodifiable(_recurring);

  ExpenseProvider({this.notifier}) {
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode');
    if (isDark != null) {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    }
    _monthlyBudget = prefs.getDouble('monthlyBudget');
    final categoryJson = prefs.getString('categoryBudgets');
    if (categoryJson != null) {
      _categoryBudgets = (jsonDecode(categoryJson) as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      );
    }
    _budgetAlertsEnabled = prefs.getBool('budgetAlerts') ?? true;
    final minutes = prefs.getInt('reminderMinutes');
    if (minutes != null) {
      _reminderTime = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    }
    _recurring = _readRecurring(prefs);
    _appLockEnabled = prefs.getBool(appLockKey) ?? false;
    for (final c in currencySymbols.keys) {
      if (prefs.getDouble('rate_$c') case final rate?) _rates[c] = rate;
    }
    _prefsLoaded = true;
    notifyListeners();
  }

  static List<RecurringRule> _readRecurring(SharedPreferences prefs) {
    final json = prefs.getString('recurring');
    if (json == null) return [];
    return [
      for (final r in jsonDecode(json) as List)
        RecurringRule.fromJson(r as Map<String, dynamic>),
    ];
  }

  Future<void> _saveRecurring(List<RecurringRule> rules) async {
    _recurring = [...rules]..sort((a, b) => a.next.compareTo(b.next));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'recurring',
      jsonEncode([for (final r in _recurring) r.toJson()]),
    );
  }

  /// Adds the entries of every recurring rule that fell due up to [now],
  /// then loads all entries. Call at startup.
  Future<void> start({DateTime? now, bool pruneReceipts = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rules = <RecurringRule>[];
      final due = <Expense>[];
      for (final rule in _readRecurring(prefs)) {
        final (entries, moved) = dueEntries(rule, now ?? DateTime.now());
        due.addAll(entries);
        rules.add(moved);
      }
      for (final e in due) {
        await ExpenseDatabase.instance.create(e);
      }
      await _saveRecurring(rules);
    } catch (e) {
      debugPrint('Error adding recurring entries: $e');
    }
    await loadExpenses();
    if (pruneReceipts) {
      try {
        await Receipts.prune({
          for (final e in _expenses)
            if (e.receipt case final r?) r,
        });
      } catch (e) {
        debugPrint('Receipt cleanup failed: $e');
      }
    }
  }

  /// Adds [expense] and repeats it on the same day of every following month.
  Future<void> addRecurring(Expense expense) async {
    await addExpense(expense);
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    await _saveRecurring([..._recurring, RecurringRule.from(expense, id: id)]);
    await start();
  }

  /// Stops a recurring entry; entries already added stay.
  Future<void> deleteRecurring(String id) async {
    await _saveRecurring(_recurring.where((r) => r.id != id).toList());
    notifyListeners();
  }

  /// Pass null to remove the category's budget.
  Future<void> setCategoryBudget(String category, double? budget) async {
    if (budget == null) {
      _categoryBudgets.remove(category);
    } else {
      _categoryBudgets[category] = budget;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('categoryBudgets', jsonEncode(_categoryBudgets));
    notifyListeners();
  }

  /// Preferences key of the app lock; main() reads it before the first frame.
  static const appLockKey = 'appLock';

  /// Last ₺ rate used for [currency], offered for the next entry.
  double? rateFor(String currency) => _rates[currency];

  Future<void> setRate(String currency, double rate) async {
    _rates[currency] = rate;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('rate_$currency', rate);
  }

  Future<void> setAppLockEnabled(bool enabled) async {
    _appLockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(appLockKey, enabled);
    notifyListeners();
  }

  Future<void> setBudgetAlertsEnabled(bool enabled) async {
    if (enabled) await notifier?.requestPermission();
    _budgetAlertsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('budgetAlerts', enabled);
    notifyListeners();
  }

  /// Pass null to turn the reminder off.
  Future<void> setReminderTime(TimeOfDay? time) async {
    if (time == null) {
      await notifier?.cancelDailyReminder();
    } else {
      await notifier?.requestPermission();
      await notifier?.scheduleDailyReminder(time);
    }
    _reminderTime = time;
    final prefs = await SharedPreferences.getInstance();
    if (time == null) {
      await prefs.remove('reminderMinutes');
    } else {
      await prefs.setInt('reminderMinutes', time.hour * 60 + time.minute);
    }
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

  /// Income and spending entries of the selected month.
  List<Expense> get currentMonthEntries {
    return _expenses
        .where(
          (e) =>
              e.date.month == _selectedDate.month &&
              e.date.year == _selectedDate.year,
        )
        .toList();
  }

  /// Spending entries of the selected month.
  List<Expense> get currentMonthExpenses =>
      currentMonthEntries.where((e) => !e.isIncome).toList();

  double getIncomeForMonth(int month, int year) => _expenses
      .where((e) => e.isIncome && e.date.month == month && e.date.year == year)
      .fold(0, (sum, e) => sum + e.amount);

  double getCategoryTotalForMonth(String category, int month, int year) =>
      getExpensesByMonth(month, year)
          .where((e) => e.category == category)
          .fold(0, (sum, e) => sum + e.amount);

  Future<void> addExpense(Expense expense) =>
      _writeAndAlert(expense, () => ExpenseDatabase.instance.create(expense));

  /// Adds a copy of [template] dated [date] (default: now); returns it
  /// with its new id.
  Future<Expense> repeatEntry(Expense template, {DateTime? date}) async {
    final entry = Expense(
      category: template.category,
      amount: template.amount,
      date: date ?? DateTime.now(),
      color: template.color,
      isIncome: template.isIncome,
      currency: template.currency,
      originalAmount: template.originalAmount,
    );
    late Expense created;
    await _writeAndAlert(entry, () async {
      created = await ExpenseDatabase.instance.create(entry);
    });
    return created;
  }

  /// Most recently added entries with distinct category, amount and type,
  /// newest first: candidates for one-tap re-adding.
  List<Expense> recentTemplates({int limit = 5}) {
    final byAdded = [..._expenses]
      ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    final seen = <(String, double, bool)>{};
    return [
      for (final e in byAdded)
        if (seen.add((e.category, e.amount, e.isIncome))) e,
    ].take(limit).toList();
  }

  /// Runs [write], reloads, then warns about any budget [expense] pushed past
  /// 80% or 100%. Only the real current month triggers warnings.
  Future<void> _writeAndAlert(
    Expense expense,
    Future<void> Function() write,
  ) async {
    final now = DateTime.now();
    final watch =
        !expense.isIncome &&
        _budgetAlertsEnabled &&
        notifier != null &&
        expense.date.year == now.year &&
        expense.date.month == now.month;
    final budgets = {
      if (_monthlyBudget != null) null: _monthlyBudget!,
      if (_categoryBudgets[expense.category] case final b?) expense.category: b,
    };
    double spent(String? category) => category == null
        ? getTotalForMonth(now.month, now.year)
        : getCategoryTotalForMonth(category, now.month, now.year);
    final before = {for (final c in budgets.keys) c: spent(c)};

    await write();
    await loadExpenses();
    if (!watch) return;

    for (final MapEntry(key: category, value: budget) in budgets.entries) {
      final message = budgetAlert(
        label: category == null ? 'Aylık bütçe' : '$category bütçesi',
        before: before[category]!,
        after: spent(category),
        budget: budget,
      );
      if (message != null) {
        // One notification slot per budget, so a newer warning replaces it.
        await notifier!.show(
          1 + (category.hashCode & 0x7fffffff) % 100000,
          'Bütçe uyarısı',
          message,
        );
      }
    }
  }

  Future<void> deleteExpense(int id) async {
    await ExpenseDatabase.instance.delete(id);
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) =>
      _writeAndAlert(expense, () => ExpenseDatabase.instance.update(expense));

  /// Replaces all entries and budgets with the backup's contents.
  Future<void> restoreBackup(Backup backup) async {
    await ExpenseDatabase.instance.replaceAll(backup.expenses);
    _categoryBudgets = {...backup.categoryBudgets};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('categoryBudgets', jsonEncode(_categoryBudgets));
    await _saveRecurring(backup.recurring);
    await setMonthlyBudget(backup.monthlyBudget);
    await loadExpenses();
  }

  Backup get backup => Backup(
    expenses: _expenses,
    monthlyBudget: _monthlyBudget,
    categoryBudgets: _categoryBudgets,
    recurring: _recurring,
  );

  /// Distinct category names mapped to their most recently used color,
  /// for spending or (with [income]) income entries.
  /// Relies on _expenses being ordered newest first (see readAllExpenses).
  Map<String, int> knownCategories({bool income = false}) {
    final categories = <String, int>{};
    for (final e in _expenses.where((e) => e.isIncome == income)) {
      categories.putIfAbsent(e.category, () => e.color);
    }
    return categories;
  }

  /// Spending entries of a month (1-12); income is left out.
  List<Expense> getExpensesByMonth(int month, int year) {
    return _expenses
        .where(
          (e) => !e.isIncome && e.date.month == month && e.date.year == year,
        )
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
