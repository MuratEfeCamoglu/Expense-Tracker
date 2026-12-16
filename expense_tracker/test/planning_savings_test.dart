import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/models/recurring.dart';
import 'package:expense_tracker/models/savings_goal.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/screens/add_expense_page.dart';
import 'package:expense_tracker/screens/main_shell.dart';
import 'package:expense_tracker/utils/backup.dart';
import 'package:expense_tracker/utils/category_icons.dart';
import 'package:expense_tracker/utils/format.dart';
import 'package:expense_tracker/utils/planning.dart';
import 'package:expense_tracker/widgets/spending_calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Expense entry(double amount, DateTime date, {bool income = false}) =>
    Expense(category: 'X', amount: amount, date: date, isIncome: income);

void main() {
  group('SavingsGoal', () {
    final goal = SavingsGoal(
      id: 'g',
      name: 'Tatil',
      target: 12000,
      color: 0xFF2E7D32,
      deadline: DateTime(2026, 12, 20),
      deposits: [SavingsDeposit(3000, DateTime(2026, 6, 1))],
    );

    test('json round trip keeps every field', () {
      final back = SavingsGoal.fromJson(goal.toJson());
      expect(back.name, 'Tatil');
      expect(back.target, 12000);
      expect(back.deadline, DateTime(2026, 12, 20));
      expect(back.saved, 3000);
      expect(back.progress, 0.25);
    });

    test('monthlyNeeded spreads the rest over the months left', () {
      // July to December, both included: 6 months for 9000.
      expect(goal.monthlyNeeded(DateTime(2026, 7, 15)), 1500);
      // Past the deadline the whole rest is due now.
      expect(goal.monthlyNeeded(DateTime(2027, 2, 1)), 9000);
      expect(
        goal.copyWith(deadline: () => null).monthlyNeeded(DateTime(2026)),
        isNull,
      );
    });
  });

  group('monthPlan', () {
    final month = DateTime(2026, 4);
    final entries = [
      entry(1000, DateTime(2026, 4, 2)),
      entry(30000, DateTime(2026, 4, 1), income: true),
      entry(999, DateTime(2026, 3, 2)),
    ];

    test('totals spending per day and per calendar week', () {
      // April 2026 starts on a Wednesday: rows are 1-5, 6-12, ... 27-30.
      final days = dailySpending([
        entry(100, DateTime(2026, 4, 1)),
        entry(50, DateTime(2026, 4, 1, 18)),
        entry(999, DateTime(2026, 4, 2), income: true),
        entry(20, DateTime(2026, 4, 6)),
        entry(30, DateTime(2026, 4, 30)),
        entry(77, DateTime(2026, 5, 1)),
      ], month);
      expect(days.length, 30);
      expect(days[0], 150);
      expect(days[1], 0);
      expect(days[5], 20);
      expect(firstWeekdayOffset(month), 2);
      expect(weeklySpending(days, month), [150, 20, 0, 0, 30]);
    });

    testWidgets('spending calendar shows day and week totals', (tester) async {
      await initializeDateFormatting('tr_TR');
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final days = List<double>.filled(30, 0)
        ..[0] = 150
        ..[5] = 20;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpendingCalendar(month: month, days: days),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Hafta'), findsOneWidget);
      await tester.tap(find.text('6'));
      await tester.pump();
      expect(find.textContaining(formatMoney(20)), findsOneWidget);
      await tester.tap(find.text('1.'));
      await tester.pump();
      expect(find.textContaining('1–5'), findsOneWidget);
      expect(find.textContaining(formatMoney(150)), findsOneWidget);
    });

    test('spreads the budget left over the remaining days', () {
      final plan = monthPlan(
        entries: entries,
        month: month,
        now: DateTime(2026, 4, 21),
        budget: 11000,
      );
      expect(plan.spent, 1000);
      expect(plan.income, 30000);
      expect(plan.daysLeft, 10);
      expect(plan.remaining, 10000);
      expect(plan.dailyAllowance, 1000);
      expect(plan.plannedSavings, 19000);
    });

    test('falls back to the larger income and to income as the limit', () {
      final plan = monthPlan(
        entries: entries,
        month: month,
        now: DateTime(2026, 4, 1),
        expectedIncome: 40000,
      );
      expect(plan.income, 40000);
      expect(plan.remaining, 39000);
      expect(plan.daysLeft, 30);
      expect(plan.plannedSavings, 39000);
    });

    test('has no allowance when overspent or for a past month', () {
      final over = monthPlan(
        entries: entries,
        month: month,
        now: DateTime(2026, 4, 10),
        budget: 500,
      );
      expect(over.dailyAllowance, 0);
      final past = monthPlan(
        entries: entries,
        month: month,
        now: DateTime(2026, 6, 1),
        budget: 5000,
      );
      expect(past.daysLeft, 0);
      expect(past.dailyAllowance, isNull);
    });
  });

  test('upcomingRecurring lists only dates not added yet', () {
    RecurringRule rule(String id, int day, DateTime next) => RecurringRule(
      id: id,
      category: id,
      amount: 100,
      color: 0,
      isIncome: false,
      day: day,
      next: next,
    );
    final rules = [
      rule('rent', 5, DateTime(2026, 5, 5)), // April's already added
      rule('phone', 20, DateTime(2026, 4, 20)),
      rule('gym', 31, DateTime(2026, 4, 30)),
    ];
    final upcoming = upcomingRecurring(rules, DateTime(2026, 4));
    expect([for (final u in upcoming) u.rule.id], ['phone', 'gym']);
    expect(upcoming.last.date, DateTime(2026, 4, 30));
  });

  test('categoryStyle finds services and generic categories', () {
    expect(categoryStyle('YouTube Premium')!.brandColor, 0xFFFF0000);
    expect(categoryStyle('spotify')!.icon, Icons.graphic_eq_rounded);
    expect(categoryStyle('Claude Pro')!.icon, Icons.auto_awesome_rounded);
    expect(categoryStyle('MARKET')!.icon, Icons.shopping_cart_rounded);
    expect(categoryStyle('Akaryakıt')!.icon, Icons.local_gas_station_rounded);
    expect(categoryStyle('İLAÇ')!.icon, Icons.local_hospital_rounded);
    expect(categoryStyle('Su faturası')!.icon, Icons.water_drop_rounded);
    expect(categoryStyle('Kira geliri')!.icon, Icons.home_work_rounded);
    // Short keywords only match whole words.
    expect(categoryStyle('Sushi')?.icon, isNot(Icons.water_drop_rounded));
    expect(categoryStyle('Xyz'), isNull);
    // Order matters: these would otherwise hit an earlier, broader rule.
    expect(categoryStyle('Oyuncak')!.icon, Icons.toys_rounded);
    expect(categoryStyle('Harçlık')!.icon, Icons.savings_rounded);
    expect(categoryStyle('Ev eşyası')!.icon, Icons.weekend_rounded);
    expect(categoryStyle('Pastane')!.icon, Icons.bakery_dining_rounded);
  });

  test('every preset category gets an icon', () {
    for (final (name, _) in [
      ...categoryPresets,
      ...incomePresets,
      ...subscriptionPresets,
    ]) {
      expect(categoryStyle(name), isNotNull, reason: name);
    }
  });

  test('upperTr keeps the Turkish dotted capital I', () {
    expect(upperTr('Gelir kaynakları'), 'GELİR KAYNAKLARI');
    expect(upperTr('nisan 2026'), 'NİSAN 2026');
  });

  test('savingsRate and categoryTotals', () {
    expect(savingsRate(0, 10), isNull);
    expect(savingsRate(1000, 250), 0.75);
    final totals = categoryTotals([
      Expense(category: 'A', amount: 10, date: DateTime(2026)),
      Expense(category: 'B', amount: 30, date: DateTime(2026)),
      Expense(category: 'A', amount: 5, date: DateTime(2026)),
    ]);
    expect(
      [for (final t in totals) (t.category, t.amount)],
      [('B', 30.0), ('A', 15.0)],
    );
  });

  test('backup keeps savings goals and reads old backups', () {
    final backup = Backup(
      expenses: const [],
      savingsGoals: [
        SavingsGoal(
          id: 'g',
          name: 'Araba',
          target: 500000,
          color: 1,
          deposits: [SavingsDeposit(100, DateTime(2026))],
        ),
      ],
    );
    final restored = parseBackup(backupToJson(backup));
    expect(restored.savingsGoals.single.name, 'Araba');
    expect(restored.savingsGoals.single.saved, 100);
    expect(
      parseBackup(
        '{"format":"expense_tracker_backup","entries":[]}',
      ).savingsGoals,
      isEmpty,
    );
  });

  group('provider', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('goals and expected income survive a restart', () async {
      final provider = ExpenseProvider();
      await Future<void>.delayed(Duration.zero);
      await provider.saveGoal(
        const SavingsGoal(id: 'g', name: 'Tatil', target: 1000, color: 1),
      );
      await provider.depositToGoal('g', 400);
      await provider.depositToGoal('g', -100);
      await provider.setExpectedIncome(25000);

      final again = ExpenseProvider();
      await Future<void>.delayed(Duration.zero);
      expect(again.savingsGoals.single.saved, 300);
      expect(again.expectedIncome, 25000);

      await again.deleteGoal('g');
      expect(again.savingsGoals, isEmpty);
    });
  });

  testWidgets('bottom bar opens every page', (tester) async {
    await initializeDateFormatting('tr_TR');
    final previousLocale = Intl.defaultLocale;
    Intl.defaultLocale = 'tr_TR';
    addTearDown(() => Intl.defaultLocale = previousLocale);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> open(String tab, String expected) async {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.text(expected), findsWidgets);
    }

    await open('Gelir-Gider', 'GELİR KAYNAKLARI');
    await open('Tasarruf', 'Henüz tasarruf hedefi yok');
    await open('Planlama', 'BU AYIN PLANI');
    // Analysis opens from the home page's top bar.
    await open('Ana Sayfa', 'Ana Sayfa');
    await tester.tap(find.byTooltip('Analiz'));
    await tester.pumpAndSettle();
    expect(find.text('Aylık ortalama'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Add a goal from the savings page.
    await open('Tasarruf', 'Henüz tasarruf hedefi yok');
    await tester.tap(find.byTooltip('Hedef ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Hedef adı'),
      'Tatil',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Hedef tutar'),
      '5000',
    );
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Tatil'), findsOneWidget);
    expect(find.text('Henüz tasarruf hedefi yok'), findsNothing);
  });

  testWidgets('home and add page fit a small phone without overflow', (
    tester,
  ) async {
    await initializeDateFormatting('tr_TR');
    final previousLocale = Intl.defaultLocale;
    Intl.defaultLocale = 'tr_TR';
    addTearDown(() => Intl.defaultLocale = previousLocale);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Önceki ay'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Kayıt ekle'));
    await tester.pumpAndSettle();
    expect(find.byType(AddExpensePage), findsOneWidget);
    // The keyboard waits for the page transition, then takes the amount.
    expect(
      tester
          .widget<TextField>(find.byType(TextField).first)
          .focusNode!
          .hasFocus,
      isTrue,
    );
    await tester.tap(find.textContaining('Tümü'));
    await tester.pumpAndSettle();
    // Overflow would have thrown a FlutterError and failed the test.
    expect(tester.takeException(), isNull);
  });
}
