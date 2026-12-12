import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/screens/add_expense_page.dart';
import 'package:expense_tracker/services/month_widget.dart';
import 'package:expense_tracker/services/receipts.dart';
import 'package:expense_tracker/utils/backup.dart';
import 'package:expense_tracker/utils/csv.dart';
import 'package:expense_tracker/utils/format.dart';
import 'package:expense_tracker/widgets/expense_item.dart';

final _usd = Expense(
  category: 'Otel',
  amount: 3400,
  date: DateTime(2026, 7, 3),
  currency: 'USD',
  originalAmount: 100,
  receipt: 'receipt_1.jpg',
);

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  group('currency', () {
    test('formatCurrency uses the right symbol', () {
      expect(formatCurrency(20, 'USD'), '\$20,00');
      expect(formatCurrency(15.5, 'EUR'), '€15,50');
      expect(formatCurrency(42, 'TRY'), '₺42,00');
    });

    test('model round trip keeps currency and receipt', () {
      final back = Expense.fromMap(_usd.toMap());
      expect(back.currency, 'USD');
      expect(back.originalAmount, 100);
      expect(back.receipt, 'receipt_1.jpg');
      expect(back.isForeign, isTrue);
      // Rows from before version 5 have no such columns.
      final old = Expense.fromMap({
        'category': 'A',
        'amount': 1,
        'date': '2026-01-01T00:00:00.000',
      });
      expect(old.currency, 'TRY');
      expect(old.isForeign, isFalse);
    });

    test('backup keeps currency but not the receipt photo', () {
      final restored = parseBackup(backupToJson(Backup(expenses: [_usd])));
      final e = restored.expenses.single;
      expect((e.amount, e.currency, e.originalAmount), (3400.0, 'USD', 100.0));
      expect(e.receipt, isNull);
    });

    test('CSV adds the paid amount and currency', () {
      expect(
        expensesToCsv([_usd]),
        contains('2026-07-03;Gider;Otel;3400,00;#000000;100,00;USD\r\n'),
      );
    });

    testWidgets('list item shows the foreign amount under ₺', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpenseItem(
              expense: Expense(
                category: 'Otel',
                amount: 3400,
                date: DateTime(2026, 7, 3),
                currency: 'USD',
                originalAmount: 100,
              ),
              onDelete: null,
              onEdit: null,
            ),
          ),
        ),
      );
      expect(find.text('₺3.400,00'), findsOneWidget);
      expect(find.text('\$100,00'), findsOneWidget);
    });

    testWidgets('add page converts with the remembered rate', (tester) async {
      SharedPreferences.setMockInitialValues({'rate_USD': 34.0});
      final provider = ExpenseProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: AddExpensePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Para birimi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('\$  USD'));
      await tester.pumpAndSettle();

      expect(find.text('1 \$ = ? ₺'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '20');
      await tester.pump();
      expect(find.text('Kaydedilecek: ₺680,00'), findsOneWidget);
    });
  });

  group('month widget', () {
    Future<ExpenseProvider> providerWith(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final provider = ExpenseProvider();
      await pumpEventQueue();
      return provider;
    }

    test('no budget: only the month and its spending', () async {
      final data = monthWidgetData(
        await providerWith({}),
        DateTime(2026, 12, 11),
      );
      expect(data.title, 'Aralık 2026');
      expect(data.spent, '₺0,00');
      expect(data.budget, isNull);
      expect(data.over, isFalse);
    });

    test('shows what is left of the budget', () async {
      final provider = await providerWith({'monthlyBudget': 1000.0});
      final data = monthWidgetData(provider, DateTime(2026, 12, 11));
      expect(data.budget, '₺1.000,00 kaldı / ₺1.000,00');
      expect(data.over, isFalse);
    });
  });

  group('receipts', () {
    late Directory temp;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('receipts_');
      Receipts.baseDirectory = () async => temp;
    });
    tearDown(() => temp.deleteSync(recursive: true));

    test('save copies the photo; prune keeps only referenced ones', () async {
      final source = File('${temp.path}/IMG_1.JPG')..writeAsStringSync('x');
      final kept = await Receipts.save(source.path);
      final orphan = await Receipts.save(source.path);
      expect(kept, endsWith('.jpg'));
      expect(kept, isNot(orphan));
      expect((await Receipts.file(kept)).readAsStringSync(), 'x');

      expect(await Receipts.prune({kept}), 1);
      expect((await Receipts.file(kept)).existsSync(), isTrue);
      expect((await Receipts.file(orphan)).existsSync(), isFalse);
    });
  });
}
