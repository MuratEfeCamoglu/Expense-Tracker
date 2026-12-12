import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:expense_tracker/database/expense_database.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/services/month_widget.dart';
import 'package:expense_tracker/services/notification_service.dart';
import 'package:expense_tracker/services/receipts.dart';
import 'package:expense_tracker/widgets/quick_add_sheet.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

class _RecordingNotifier implements AppNotifier {
  final shown = <String>[];

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> show(int id, String title, String body) async => shown.add(body);

  @override
  Future<void> scheduleDailyReminder(TimeOfDay time) async {}

  @override
  Future<void> cancelDailyReminder() async {}
}

Expense _e(
  String category,
  double amount,
  DateTime date, {
  int color = 0xFF000000,
  bool income = false,
}) => Expense(
  category: category,
  amount: amount,
  date: date,
  color: color,
  isIncome: income,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // A private folder, so test files running in parallel don't share a db.
    await databaseFactory.setDatabasesPath(
      Directory.systemTemp.createTempSync('expense_db_').path,
    );
  });

  final db = ExpenseDatabase.instance;

  group('ExpenseDatabase', () {
    // Runs first: it needs the singleton not to have opened the file yet.
    test('upgrades a version 3 database to 5 and keeps its rows', () async {
      final path = p.join(await getDatabasesPath(), 'expenses_v4.db');
      final old = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          singleInstance: false,
          onCreate: (db, _) => db.execute('''
CREATE TABLE expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL,
  amount REAL NOT NULL, date TEXT NOT NULL, color INTEGER NOT NULL,
  month INTEGER NOT NULL, year INTEGER NOT NULL)'''),
        ),
      );
      await old.insert('expenses', {
        'category': 'Eski',
        'amount': 12.5,
        'date': DateTime(2024, 5, 1).toIso8601String(),
        'color': 0xFF112233,
        'month': 5,
        'year': 2024,
      });
      await old.close();

      final rows = await db.readAllExpenses();
      expect(rows.single.category, 'Eski');
      expect(rows.single.isIncome, isFalse);
      expect(rows.single.color, 0xFF112233);
      final columns = await (await db.database).rawQuery(
        'PRAGMA table_info(expenses)',
      );
      expect(
        columns.map((c) => c['name']),
        containsAll(['is_income', 'currency', 'original_amount', 'receipt']),
      );
      expect(rows.single.currency, 'TRY');
      // The new column is writable after the upgrade.
      await db.create(_e('Maaş', 1, DateTime(2024, 6), income: true));
      expect((await db.readAllExpenses()).first.isIncome, isTrue);
    });

    setUp(() => db.replaceAll([]));

    test('create assigns ids; readAll returns newest first', () async {
      final a = await db.create(_e('A', 1, DateTime(2026, 1, 5)));
      final b = await db.create(_e('B', 2, DateTime(2026, 3, 5)));
      final c = await db.create(_e('C', 3, DateTime(2026, 2, 5)));
      expect({a.id, b.id, c.id}.length, 3);
      expect((await db.readAllExpenses()).map((e) => e.category), [
        'B',
        'C',
        'A',
      ]);
      expect((await db.readExpense(c.id!)).amount, 3);
    });

    test('update and delete change only the given row', () async {
      final a = await db.create(_e('A', 1, DateTime(2026)));
      final b = await db.create(_e('B', 2, DateTime(2026)));
      await db.update(
        Expense(
          id: a.id,
          category: 'A2',
          amount: 10,
          date: DateTime(2026, 2),
          isIncome: true,
        ),
      );
      final updated = await db.readExpense(a.id!);
      expect(updated.category, 'A2');
      expect(updated.isIncome, isTrue);
      expect(updated.toMap()['month'], 2);

      expect(await db.delete(b.id!), 1);
      expect(() => db.readExpense(b.id!), throwsException);
      expect((await db.readAllExpenses()).length, 1);
    });

    test('currency and receipt columns are stored', () async {
      final saved = await db.create(
        Expense(
          category: 'Otel',
          amount: 3400,
          date: DateTime(2026, 7),
          currency: 'USD',
          originalAmount: 100,
          receipt: 'receipt_1.jpg',
        ),
      );
      final read = await db.readExpense(saved.id!);
      expect(read.currency, 'USD');
      expect(read.originalAmount, 100);
      expect(read.receipt, 'receipt_1.jpg');
    });

    test('replaceAll swaps every row', () async {
      await db.create(_e('Eski', 1, DateTime(2025)));
      await db.replaceAll([
        _e('Yeni1', 1, DateTime(2026)),
        _e('Yeni2', 2, DateTime(2026), income: true),
      ]);
      final rows = await db.readAllExpenses();
      expect(rows.map((e) => e.category).toSet(), {'Yeni1', 'Yeni2'});
      expect(rows.where((e) => e.isIncome).single.category, 'Yeni2');
    });
  });

  group('ExpenseProvider with database', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await db.replaceAll([]);
    });

    Future<ExpenseProvider> seeded(List<Expense> entries) async {
      await db.replaceAll(entries);
      final provider = ExpenseProvider();
      await provider.loadExpenses();
      return provider;
    }

    test('month queries separate income and months', () async {
      final provider = await seeded([
        _e('Market', 100, DateTime(2026, 3, 2), color: 1),
        _e('Market', 50, DateTime(2026, 3, 20), color: 2),
        _e('Kira', 1000, DateTime(2026, 3, 1), color: 3),
        _e('Maaş', 5000, DateTime(2026, 3, 1), income: true),
        _e('Market', 70, DateTime(2026, 4, 1), color: 1),
        _e('Market', 999, DateTime(2025, 3, 1), color: 1),
      ]);

      expect(provider.getTotalForMonth(3, 2026), 1150);
      expect(provider.getIncomeForMonth(3, 2026), 5000);
      expect(provider.getCategoryTotalForMonth('Market', 3, 2026), 150);
      expect(provider.getExpensesByMonth(3, 2026).length, 3);
      expect(provider.getMonthlyTotals(2026)[4], 70);

      provider.updateSelectedMonth(DateTime(2026, 3));
      expect(provider.currentMonthEntries.length, 4);
      expect(provider.currentMonthExpenses.length, 3);

      final segments = provider.getMonthlyChartSegments(2026)[3]!;
      final byColor = {for (final s in segments) s['color']: s['amount']};
      expect(byColor, {1: 100.0, 2: 50.0, 3: 1000.0});
    });

    test('knownCategories keeps the newest color per type', () async {
      final provider = await seeded([
        _e('Market', 1, DateTime(2026, 1), color: 1),
        _e('Market', 1, DateTime(2026, 2), color: 2),
        _e('Maaş', 1, DateTime(2026, 2), color: 9, income: true),
      ]);
      expect(provider.knownCategories(), {'Market': 2});
      expect(provider.knownCategories(income: true), {'Maaş': 9});
    });

    test('update and delete reload the list', () async {
      final provider = await seeded([_e('Market', 10, DateTime(2026))]);
      final entry = provider.expenses.single;
      await provider.updateExpense(
        Expense(id: entry.id, category: 'Pazar', amount: 20, date: entry.date),
      );
      expect(provider.expenses.single.category, 'Pazar');
      await provider.deleteExpense(entry.id!);
      expect(provider.expenses, isEmpty);
    });

    test('recentTemplates dedupes by category, amount and type', () async {
      final provider = ExpenseProvider();
      // Insertion order (ids) decides "recent", not the entry date.
      for (final e in [
        _e('Kahve', 60, DateTime(2026, 5)),
        _e('Market', 300, DateTime(2026, 1)),
        _e('Kahve', 60, DateTime(2026, 2)),
        _e('Kahve', 75, DateTime(2026, 3)),
        _e('Kahve', 75, DateTime(2026, 3), income: true),
      ]) {
        await provider.addExpense(e);
      }
      final recent = provider.recentTemplates(limit: 3);
      expect(recent.map((e) => (e.category, e.amount, e.isIncome)), [
        ('Kahve', 75.0, true),
        ('Kahve', 75.0, false),
        ('Kahve', 60.0, false),
      ]);
    });

    test('repeatEntry copies a template with a new date and id', () async {
      final provider = await seeded([
        _e('Kahve', 60, DateTime(2026, 1, 1), color: 7),
      ]);
      final template = provider.expenses.single;
      final copy = await provider.repeatEntry(
        template,
        date: DateTime(2026, 6, 1),
      );
      expect(copy.id, isNot(template.id));
      expect(copy.color, 7);
      expect(provider.expenses.length, 2);
      expect(provider.getTotalForMonth(6, 2026), 60);
    });

    test('budget alerts fire at 80% and 100% of this month', () async {
      final notifier = _RecordingNotifier();
      SharedPreferences.setMockInitialValues({
        'monthlyBudget': 100.0,
        'categoryBudgets': '{"Market":50}',
      });
      final provider = ExpenseProvider(notifier: notifier);
      await pumpEventQueue();
      final now = DateTime.now();

      await provider.addExpense(_e('Kahve', 85, now));
      expect(notifier.shown, ['Aylık bütçe %80\'e ulaştı: ₺85,00 / ₺100,00']);

      await provider.addExpense(_e('Market', 60, now));
      expect(notifier.shown.length, 3);
      expect(notifier.shown.skip(1), everyElement(contains('aşıldı')));

      // Past months and income never alert.
      await provider.addExpense(_e('Market', 500, DateTime(2020)));
      await provider.addExpense(_e('Maaş', 500, now, income: true));
      expect(notifier.shown.length, 3);
    });

    test(
      'undoing a delete restores the entry without a second alert',
      () async {
        final notifier = _RecordingNotifier();
        SharedPreferences.setMockInitialValues({'monthlyBudget': 100.0});
        final provider = ExpenseProvider(notifier: notifier);
        await pumpEventQueue();
        await provider.addExpense(_e('Kira', 120, DateTime.now()));
        expect(notifier.shown.length, 1);

        final entry = provider.expenses.single;
        await provider.deleteExpense(entry.id!);
        await provider.restoreExpense(entry);
        expect(provider.expenses.single.id, entry.id);
        expect(notifier.shown.length, 1);
      },
    );

    test('month widget reports a budget overrun', () async {
      await initializeDateFormatting('tr_TR');
      SharedPreferences.setMockInitialValues({'monthlyBudget': 1000.0});
      final now = DateTime.now();
      final provider = await seeded([
        _e('Kira', 1200, now),
        _e('Maaş', 5000, now, income: true),
      ]);
      await pumpEventQueue();
      final data = monthWidgetData(provider, now);
      expect(data.spent, '₺1.200,00');
      expect(data.budget, '₺200,00 aşıldı / ₺1.000,00');
      expect(data.over, isTrue);
    });

    test('start removes receipt photos no entry uses', () async {
      final temp = Directory.systemTemp.createTempSync('receipts_');
      addTearDown(() => temp.deleteSync(recursive: true));
      Receipts.baseDirectory = () async => temp;
      final dir = await Receipts.directory();
      File('${dir.path}/used.jpg').writeAsStringSync('x');
      File('${dir.path}/orphan.jpg').writeAsStringSync('x');
      await db.replaceAll([
        Expense(
          category: 'Market',
          amount: 1,
          date: DateTime(2026),
          receipt: 'used.jpg',
        ),
      ]);

      await ExpenseProvider().start(pruneReceipts: true);
      expect(dir.listSync().map((f) => f.uri.pathSegments.last), ['used.jpg']);
    });

    test('app lock preference persists', () async {
      final provider = ExpenseProvider();
      await pumpEventQueue();
      expect(provider.prefsLoaded, isTrue);
      expect(provider.appLockEnabled, isFalse);
      await provider.setAppLockEnabled(true);
      final reloaded = ExpenseProvider();
      await pumpEventQueue();
      expect(reloaded.appLockEnabled, isTrue);
    });
  });

  testWidgets('quick add sheet re-adds a recent entry, undo removes it', (
    tester,
  ) async {
    await initializeDateFormatting('tr_TR');
    SharedPreferences.setMockInitialValues({});
    final provider = ExpenseProvider();
    await tester.runAsync(() async {
      await db.replaceAll([_e('Kahve', 60, DateTime(2026, 1, 1))]);
      await provider.loadExpenses();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showQuickAdd(context),
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(find.text('Hızlı ekle'), findsOneWidget);

    // sqflite answers in real time; its callbacks then run on pump.
    Future<void> settleDb(int count) async {
      for (var i = 0; i < 50 && provider.expenses.length != count; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    await tester.tap(find.text('Kahve'));
    await settleDb(2);
    await tester.pumpAndSettle();
    expect(provider.expenses.length, 2);
    expect(find.textContaining('eklendi'), findsOneWidget);

    await tester.tap(find.text('Geri al'));
    await settleDb(1);
    expect(provider.expenses.length, 1);
  });
}
