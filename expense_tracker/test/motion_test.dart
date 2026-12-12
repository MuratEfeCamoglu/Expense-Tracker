import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/utils/format.dart';
import 'package:expense_tracker/widgets/budget_card.dart';
import 'package:expense_tracker/widgets/expense_item.dart';
import 'package:expense_tracker/widgets/motion.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

Widget _wrap(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'tr_TR';
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('AnimatedMoney counts up and settles on the value', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const AnimatedMoney(1500)));
    expect(find.text(formatMoney(1500)), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text(formatMoney(1500)), findsOneWidget);
  });

  testWidgets('AnimatedMoney shows the value at once with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const AnimatedMoney(1500), reduce: true));
    expect(find.text(formatMoney(1500)), findsOneWidget);
  });

  testWidgets('entrance animates in, and not with reduced motion', (
    tester,
  ) async {
    Widget probe() => Builder(builder: (c) => const Text('x').entrance(c));
    await tester.pumpWidget(_wrap(probe()));
    expect(find.byType(Animate), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('x'), findsOneWidget);

    await tester.pumpWidget(_wrap(probe(), reduce: true));
    expect(find.byType(Animate), findsNothing);
  });

  testWidgets('budget bar fills to the spent ratio', (tester) async {
    await tester.pumpWidget(_wrap(const BudgetCard(spent: 50, budget: 200)));
    LinearProgressIndicator bar() =>
        tester.widget(find.byType(LinearProgressIndicator));
    expect(bar().value, 0);
    await tester.pumpAndSettle();
    expect(bar().value, closeTo(0.25, 1e-9));
  });

  testWidgets('category avatar uses a Turkish capital and marks income', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        CategoryAvatar(
          expense: Expense(
            category: 'ikramiye',
            amount: 10,
            date: DateTime(2026, 1, 1),
            isIncome: true,
          ),
        ),
      ),
    );
    expect(find.text('İ'), findsOneWidget);
    expect(find.byIcon(Icons.south_west_rounded), findsOneWidget);
  });
}
