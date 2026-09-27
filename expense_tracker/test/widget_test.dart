import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/providers/expense_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Expense', () {
    test('toMap / fromMap round trip keeps all fields', () {
      final expense = Expense(
        id: 7,
        category: 'Food',
        amount: 12.5,
        date: DateTime(2026, 3, 14),
        color: 0xFF2196F3,
      );

      final map = expense.toMap();
      expect(map['month'], 3);
      expect(map['year'], 2026);

      final restored = Expense.fromMap(map);
      expect(restored.id, 7);
      expect(restored.category, 'Food');
      expect(restored.amount, 12.5);
      expect(restored.date, DateTime(2026, 3, 14));
      expect(restored.color, 0xFF2196F3);
    });

    test('fromMap accepts integer amounts', () {
      final restored = Expense.fromMap({
        'id': 1,
        'category': 'Rent',
        'amount': 500,
        'date': DateTime(2026, 1, 1).toIso8601String(),
        'color': null,
      });
      expect(restored.amount, 500.0);
      expect(restored.color, 0xFF000000);
    });
  });

  group('ExpenseProvider', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('empty provider reports zero totals for every month', () {
      final provider = ExpenseProvider();
      final totals = provider.getMonthlyTotals(2026);
      expect(totals.length, 12);
      expect(totals.values.every((v) => v == 0), isTrue);
      expect(provider.currentMonthExpenses, isEmpty);
    });

    test('toggleTheme persists the choice', () async {
      final provider = ExpenseProvider();
      await provider.toggleTheme(true);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('isDarkMode'), isTrue);
    });
  });
}
