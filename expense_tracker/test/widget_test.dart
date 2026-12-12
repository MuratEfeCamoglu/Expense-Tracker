import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/database/expense_database.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/recurring.dart';
import 'package:expense_tracker/utils/filter.dart';
import 'package:expense_tracker/utils/trend.dart';
import 'package:expense_tracker/screens/trend_page.dart';
import 'package:expense_tracker/widgets/change_text.dart';
import 'package:expense_tracker/widgets/filter_sheet.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/screens/settings_page.dart';
import 'package:expense_tracker/services/notification_service.dart';
import 'package:expense_tracker/utils/backup.dart';
import 'package:expense_tracker/utils/budget_alert.dart';
import 'package:expense_tracker/utils/comparison.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:expense_tracker/widgets/expense_item.dart';
import 'package:expense_tracker/utils/csv.dart';
import 'package:expense_tracker/utils/format.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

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
      expect(restored.isIncome, isFalse);
    });

    test('isIncome survives the round trip', () {
      final income = Expense(
        category: 'Maaş',
        amount: 40000,
        date: DateTime(2026, 3, 1),
        isIncome: true,
      );
      expect(income.toMap()['is_income'], 1);
      expect(Expense.fromMap(income.toMap()).isIncome, isTrue);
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

    test('category budgets persist across instances', () async {
      final provider = ExpenseProvider();
      await pumpEventQueue();
      await provider.setCategoryBudget('Market', 3000);
      await provider.setCategoryBudget('Kira', 18000);
      await provider.setCategoryBudget('Kira', null);

      final reloaded = ExpenseProvider();
      await pumpEventQueue();
      expect(reloaded.categoryBudgets, {'Market': 3000.0});
    });

    test('reminder schedules, persists and cancels', () async {
      final notifier = _FakeNotifier();
      final provider = ExpenseProvider(notifier: notifier);
      await pumpEventQueue();

      await provider.setReminderTime(const TimeOfDay(hour: 21, minute: 30));
      expect(notifier.scheduled, const TimeOfDay(hour: 21, minute: 30));
      expect(notifier.permissionRequests, 1);
      expect(
        (await SharedPreferences.getInstance()).getInt('reminderMinutes'),
        21 * 60 + 30,
      );

      await provider.setReminderTime(null);
      expect(notifier.scheduled, isNull);
      expect(provider.reminderTime, isNull);
    });

    test('budget alerts default on and can be turned off', () async {
      final provider = ExpenseProvider();
      await pumpEventQueue();
      expect(provider.budgetAlertsEnabled, isTrue);
      await provider.setBudgetAlertsEnabled(false);
      expect(
        (await SharedPreferences.getInstance()).getBool('budgetAlerts'),
        isFalse,
      );
    });
  });

  group('budgetAlert', () {
    String? alert(double before, double after) => budgetAlert(
      label: 'Aylık bütçe',
      before: before,
      after: after,
      budget: 1000,
    );

    test('fires once when crossing 80% and 100%', () {
      expect(alert(700, 850), contains('%80'));
      expect(alert(850, 1000), contains('aşıldı'));
      // Jumping straight past both reports the overrun only.
      expect(alert(100, 1200), contains('aşıldı'));
    });

    test('stays quiet below, within, or above thresholds', () {
      expect(alert(100, 700), isNull);
      expect(alert(820, 900), isNull);
      expect(alert(1100, 1300), isNull);
      expect(alert(900, 700), isNull);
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
        '\uFEFFTarih;Tür;Kategori;Tutar;Renk;Döviz tutarı;Döviz\r\n'
        '2026-03-01;Gider;Kira;18000,00;#000000;;\r\n'
        '2026-03-02;Gider;Market;1234,50;#4CAF50;;\r\n',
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

  test('csv marks income rows', () {
    final csv = expensesToCsv([
      Expense(
        category: 'Maaş',
        amount: 100,
        date: DateTime(2026, 3, 1),
        isIncome: true,
      ),
    ]);
    expect(csv, contains('2026-03-01;Gelir;Maaş;100,00;'));
  });

  testWidgets('tapping an entry opens edit; income shows a plus', (
    tester,
  ) async {
    await initializeDateFormatting('tr_TR');
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpenseItem(
            expense: Expense(
              id: 1,
              category: 'Maaş',
              amount: 100,
              date: DateTime(2026, 3, 1),
              isIncome: true,
            ),
            onDelete: (_) {},
            onEdit: (_) => edits++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Maaş'));
    expect(edits, 1);
    expect(find.textContaining('+'), findsOneWidget);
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

  group('comparison', () {
    setUpAll(() => initializeDateFormatting('tr_TR'));

    test('spendingChange shows direction, percent and amount', () {
      expect(spendingChange(1120, 1000), startsWith('▲ %12 · +'));
      expect(spendingChange(1120, 1000), contains('120,00'));
      expect(spendingChange(700, 1000), startsWith('▼ %30 · −'));
      expect(spendingChange(500, 500), 'Değişmedi');
      expect(spendingChange(500, 0), isNull);
    });

    test('totalsByCategory sums per name', () {
      expect(
        totalsByCategory([
          Expense(category: 'Market', amount: 10, date: DateTime(2026)),
          Expense(category: 'Market', amount: 5, date: DateTime(2026)),
          Expense(category: 'Kira', amount: 100, date: DateTime(2026)),
        ]),
        {'Market': 15.0, 'Kira': 100.0},
      );
    });
  });

  group('backup', () {
    final backup = Backup(
      expenses: [
        Expense(
          id: 9,
          category: 'Maaş',
          amount: 45000,
          date: DateTime(2026, 3, 1),
          color: 0xFF4CAF50,
          isIncome: true,
        ),
        Expense(category: 'Market', amount: 12.5, date: DateTime(2026, 3, 2)),
      ],
      monthlyBudget: 30000,
      categoryBudgets: {'Market': 3000},
    );

    test('round trips entries and budgets, dropping ids', () {
      final restored = parseBackup(backupToJson(backup));
      expect(restored.monthlyBudget, 30000);
      expect(restored.categoryBudgets, {'Market': 3000.0});
      expect(restored.expenses.length, 2);
      final income = restored.expenses.first;
      expect(income.id, isNull);
      expect(income.isIncome, isTrue);
      expect(income.amount, 45000);
      expect(income.date, DateTime(2026, 3, 1));
      expect(income.color, 0xFF4CAF50);
      expect(restored.expenses.last.isIncome, isFalse);
    });

    test('rejects files that are not backups', () {
      for (final text in ['', 'not json', '{"entries": []}', '[]']) {
        expect(
          () => parseBackup(text),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              'Geçerli bir yedek dosyası değil',
            ),
          ),
        );
      }
    });

    test('restore replaces database entries and budgets', () async {
      SharedPreferences.setMockInitialValues({'monthlyBudget': 1.0});
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      await databaseFactory.deleteDatabase(
        '${await databaseFactory.getDatabasesPath()}/expenses_v4.db',
      );
      final provider = ExpenseProvider();
      await provider.addExpense(
        Expense(category: 'Eski', amount: 1, date: DateTime(2025)),
      );

      await provider.restoreBackup(backup);
      expect(provider.expenses.map((e) => e.category).toSet(), {
        'Maaş',
        'Market',
      });
      expect(provider.monthlyBudget, 30000);
      expect(provider.categoryBudgets, {'Market': 3000.0});
    });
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

  group('filter', () {
    final all = [
      Expense(category: 'Market', amount: 100, date: DateTime(2026, 3, 1, 9)),
      Expense(category: 'Market', amount: 900, date: DateTime(2026, 3, 31, 23)),
      Expense(category: 'Kira', amount: 15000, date: DateTime(2026, 4, 1)),
    ];
    List<double> amounts(ExpenseFilter f) =>
        filterExpenses(all, f).map((e) => e.amount).toList();

    test('empty filter keeps everything', () {
      expect(const ExpenseFilter().isEmpty, isTrue);
      expect(amounts(const ExpenseFilter()), [100, 900, 15000]);
    });

    test('date range is inclusive by day', () {
      final march = ExpenseFilter(
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 31),
      );
      expect(amounts(march), [100, 900]);
      expect(amounts(ExpenseFilter(from: DateTime(2026, 4))), [15000]);
    });

    test('category and amount range combine', () {
      expect(amounts(const ExpenseFilter(categories: {'Kira'})), [15000]);
      expect(amounts(const ExpenseFilter(minAmount: 100, maxAmount: 900)), [
        100,
        900,
      ]);
      const both = ExpenseFilter(categories: {'Market'}, minAmount: 500);
      expect(amounts(both), [900]);
      expect(both.activeCount, 2);
    });
  });

  testWidgets('filter sheet returns chosen category and amounts', (
    tester,
  ) async {
    await initializeDateFormatting('tr_TR');
    ExpenseFilter? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => const FilterSheet(
                initial: ExpenseFilter(),
                categories: ['Kira', 'Market'],
              ),
            ),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Market'));
    await tester.enterText(find.widgetWithText(TextField, 'En az'), '50');
    await tester.enterText(find.widgetWithText(TextField, 'En çok'), '10');
    await tester.tap(find.text('Uygula'));
    await tester.pumpAndSettle();
    expect(result, isNull, reason: 'min > max is rejected');
    expect(find.text('En az tutar en çoktan büyük olamaz'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'En çok'), '1500,5');
    await tester.tap(find.text('Uygula'));
    await tester.pumpAndSettle();
    expect(result!.categories, {'Market'});
    expect(result!.minAmount, 50);
    expect(result!.maxAmount, 1500.5);
  });

  group('trend', () {
    final entries = [
      Expense(category: 'Market', amount: 100, date: DateTime(2025, 12, 5)),
      Expense(category: 'Market', amount: 50, date: DateTime(2026, 2, 1)),
      Expense(category: 'Kira', amount: 200, date: DateTime(2026, 2, 28)),
      Expense(
        category: 'Maaş',
        amount: 1000,
        date: DateTime(2026, 2, 1),
        isIncome: true,
      ),
      Expense(category: 'Eski', amount: 999, date: DateTime(2025, 1, 1)),
    ];

    test('covers every month, oldest first, across years', () {
      final t = monthlyTrend(entries, DateTime(2026, 2, 15), 3);
      expect(t.map((m) => m.month), [
        DateTime(2025, 12),
        DateTime(2026, 1),
        DateTime(2026, 2),
      ]);
      expect(t.map((m) => m.spent), [100, 0, 250]);
      expect(t.map((m) => m.income), [0, 0, 1000]);
    });

    test('pace projects the running month only', () {
      Expense spend(double amount, int month, int day) => Expense(
        category: 'Market',
        amount: amount,
        date: DateTime(2026, month, day),
      );
      final now = DateTime(2026, 4, 10);
      final running = monthPace([spend(300, 4, 3)], DateTime(2026, 4), now)!;
      expect(running.dailyAverage, 30);
      expect(running.projection, 900);
      expect(running.daysCounted, 10);

      // Entries dated later in the month don't count towards the pace but
      // set a floor for the projection.
      final planned = monthPace(
        [spend(100, 4, 2), spend(5000, 4, 25)],
        DateTime(2026, 4),
        now,
      )!;
      expect(planned.dailyAverage, 10);
      expect(planned.projection, 5100);

      final done = monthPace([spend(310, 3, 9)], DateTime(2026, 3), now)!;
      expect(done.dailyAverage, 10);
      expect(done.projection, isNull);

      expect(monthPace([], DateTime(2026, 5), now), isNull);
    });

    testWidgets('trend page switches between 6 and 12 months', (tester) async {
      await initializeDateFormatting('tr_TR');
      final previousLocale = Intl.defaultLocale;
      Intl.defaultLocale = 'tr_TR';
      addTearDown(() => Intl.defaultLocale = previousLocale);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(),
          child: const MaterialApp(home: TrendPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aylık ortalama'), findsOneWidget);
      final now = DateTime.now();
      String label(int back) => DateFormat(
        'MMMM y',
        'tr_TR',
      ).format(DateTime(now.year, now.month - back));
      expect(find.text(label(0)), findsOneWidget);

      await tester.tap(find.text('12 ay'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text(label(11)), findsOneWidget);
      expect(find.byType(ChangeText), findsWidgets);
    });
  });

  group('recurring', () {
    final rule = RecurringRule.from(
      Expense(category: 'Kira', amount: 15000, date: DateTime(2026, 1, 31)),
      id: '1',
    );

    test('next date clamps to short months', () {
      expect(rule.next, DateTime(2026, 2, 28));
      expect(monthlyDate(2026, 13, 15), DateTime(2027, 1, 15));
    });

    test('adds every missed month and keeps the original day', () {
      final (entries, moved) = dueEntries(rule, DateTime(2026, 4, 30, 12));
      expect(entries.map((e) => e.date), [
        DateTime(2026, 2, 28),
        DateTime(2026, 3, 31),
        DateTime(2026, 4, 30),
      ]);
      expect(entries.every((e) => e.amount == 15000), isTrue);
      expect(moved.next, DateTime(2026, 5, 31));
      expect(dueEntries(moved, DateTime(2026, 5, 30)).$1, isEmpty);
    });

    test('json round trip', () {
      final back = RecurringRule.fromJson(rule.toJson());
      expect(back.next, rule.next);
      expect(back.day, 31);
      expect(back.category, 'Kira');
    });

    test('provider adds due entries once and survives backup', () async {
      SharedPreferences.setMockInitialValues({});
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      // The database singleton may already be open from an earlier test.
      await ExpenseDatabase.instance.replaceAll([]);
      final provider = ExpenseProvider();
      final start = DateTime.now().subtract(const Duration(days: 70));
      await provider.addRecurring(
        Expense(category: 'Netflix', amount: 230, date: start),
      );
      final count = provider.expenses.length;
      expect(count, greaterThanOrEqualTo(3));
      expect(provider.recurringRules.single.next.isAfter(DateTime.now()), true);

      await provider.start();
      expect(provider.expenses.length, count);

      final restored = parseBackup(backupToJson(provider.backup));
      expect(restored.recurring.single.category, 'Netflix');
      await provider.deleteRecurring(provider.recurringRules.single.id);
      expect(provider.recurringRules, isEmpty);
    });
  });
}

class _FakeNotifier implements AppNotifier {
  TimeOfDay? scheduled;
  int permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> show(int id, String title, String body) async {}

  @override
  Future<void> scheduleDailyReminder(TimeOfDay time) async => scheduled = time;

  @override
  Future<void> cancelDailyReminder() async => scheduled = null;
}
