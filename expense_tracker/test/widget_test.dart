import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/screens/settings_page.dart';
import 'package:expense_tracker/utils/csv.dart';
import 'package:expense_tracker/utils/format.dart';
import 'package:intl/date_symbol_data_local.dart';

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

    test('monthly budget loads, persists and can be removed', () async {
      SharedPreferences.setMockInitialValues({'monthlyBudget': 5000.0});
      final provider = ExpenseProvider();
      await pumpEventQueue();
      expect(provider.monthlyBudget, 5000.0);

      await provider.setMonthlyBudget(7500);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('monthlyBudget'), 7500);

      await provider.setMonthlyBudget(null);
      expect(provider.monthlyBudget, isNull);
      expect(prefs.containsKey('monthlyBudget'), isFalse);
    });
  });

  group('format', () {
    setUpAll(() => initializeDateFormatting('tr_TR'));

    test('parseAmount accepts comma and dot decimals', () {
      expect(parseAmount('42,50'), 42.5);
      expect(parseAmount('42.50'), 42.5);
      expect(parseAmount(' 1.234,5 '), 1234.5);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount(''), isNull);
    });

    test('formatMoney uses Turkish lira format', () {
      expect(
        formatMoney(1426.06).replaceAll('\u00a0', ' '),
        contains('1.426,06'),
      );
      expect(formatMoney(1426.06), contains('₺'));
    });
  });

  group('csv', () {
    test('sorted rows, comma decimals, hex colors, BOM', () {
      final csv = expensesToCsv([
        Expense(
          category: 'Market',
          amount: 1234.5,
          date: DateTime(2026, 3, 2),
          color: 0xFF4CAF50,
        ),
        Expense(category: 'Kira', amount: 18000, date: DateTime(2026, 3, 1)),
      ]);
      expect(
        csv,
        '\uFEFFTarih;Kategori;Tutar;Renk\r\n'
        '2026-03-01;Kira;18000,00;#000000\r\n'
        '2026-03-02;Market;1234,50;#4CAF50\r\n',
      );
    });

    test('quotes separators and neutralises formulas', () {
      final csv = expensesToCsv([
        Expense(category: 'Yeme; "İçme"', amount: 1, date: DateTime(2026)),
        Expense(category: '=HYPERLINK()', amount: 1, date: DateTime(2026)),
      ]);
      expect(csv, contains(';"Yeme; ""İçme""";'));
      expect(csv, contains(";'=HYPERLINK();"));
    });
  });

  testWidgets('CSV export with no expenses shows a message', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.tap(find.text('Dışa aktar (CSV)'));
    await tester.pump();
    expect(find.text('Dışa aktarılacak harcama yok'), findsOneWidget);
  });

  group('search', () {
    setUpAll(() => initializeDateFormatting('tr_TR'));

    final all = [
      Expense(category: 'Yeme-İçme', amount: 245.08, date: DateTime(2026)),
      Expense(category: 'Market', amount: 911.79, date: DateTime(2026)),
      Expense(category: 'Ulaşım', amount: 60, date: DateTime(2026)),
    ];

    test('matches regardless of case and dotted/dotless i', () {
      expect(searchExpenses(all, 'içme').single.category, 'Yeme-İçme');
      expect(searchExpenses(all, 'IÇME').single.category, 'Yeme-İçme');
      expect(searchExpenses(all, 'MARK').single.category, 'Market');
      expect(searchExpenses(all, 'ulaşım').single.category, 'Ulaşım');
    });

    test('matches amounts and ignores blank queries', () {
      expect(searchExpenses(all, '911').single.category, 'Market');
      expect(searchExpenses(all, '245,08').single.category, 'Yeme-İçme');
      expect(searchExpenses(all, '   '), isEmpty);
      expect(searchExpenses(all, 'kira'), isEmpty);
    });
  });
}
