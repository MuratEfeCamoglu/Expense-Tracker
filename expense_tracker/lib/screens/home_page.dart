import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../models/expense.dart';
import '../utils/format.dart';
import '../utils/trend.dart';
import '../widgets/budget_card.dart';
import '../widgets/change_text.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/expense_chart.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';
import '../widgets/quick_add_sheet.dart';

import 'add_expense_page.dart';
import 'expense_search.dart';
import 'monthly_profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CustomDrawer(),
      body: Consumer<ExpenseProvider>(
        builder: (context, provider, child) {
          final selectedDate = provider.selectedDate;
          final expenses = provider.currentMonthEntries;

          // Sort by date desc
          expenses.sort((a, b) => b.date.compareTo(a.date));

          final total = provider.getTotalForMonth(
            selectedDate.month,
            selectedDate.year,
          );
          final prevMonth = DateTime(selectedDate.year, selectedDate.month - 1);
          final prevTotal = provider.getTotalForMonth(
            prevMonth.month,
            prevMonth.year,
          );
          final income = provider.getIncomeForMonth(
            selectedDate.month,
            selectedDate.year,
          );
          final spending = expenses.where((e) => !e.isIncome).toList();
          final pace = total > 0
              ? monthPace(spending, selectedDate, DateTime.now())
              : null;
          // Changing month replays the card entrances.
          final monthId = '${selectedDate.year}-${selectedDate.month}';
          var card = 0;
          Widget enter(Widget child) =>
              child.entrance(context, index: card++, id: '$monthId-$card');

          return CustomScrollView(
            slivers: [
              // Custom App Bar / Header
              SliverAppBar(
                expandedHeight: 120,
                floating: true,
                pinned: true,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                leading: Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: 'Ara',
                    onPressed: () => showSearch(
                      context: context,
                      delegate: ExpenseSearchDelegate(),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: true,
                  titlePadding: const EdgeInsets.only(bottom: 16),
                  title: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedMoney(
                        total,
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).appBarTheme.titleTextStyle?.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              final prevMonth = DateTime(
                                selectedDate.year,
                                selectedDate.month - 1,
                              );
                              provider.updateSelectedMonth(prevMonth);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.chevron_left,
                                semanticLabel: 'Önceki ay',
                                size: 24,
                                color: Theme.of(context).iconTheme.color,
                              ),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: ScaleTransition(
                                    scale: Tween(
                                      begin: 0.85,
                                      end: 1.0,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: Text(
                              DateFormat(
                                'MMMM yyyy',
                              ).format(selectedDate).toUpperCase(),
                              key: ValueKey(monthId),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.color,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              final nextMonth = DateTime(
                                selectedDate.year,
                                selectedDate.month + 1,
                              );
                              provider.updateSelectedMonth(nextMonth);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.chevron_right,
                                semanticLabel: 'Sonraki ay',
                                size: 24,
                                color: Theme.of(context).iconTheme.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (prevTotal > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: enter(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Geçen aya göre',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color
                                    ?.withValues(alpha: 0.7),
                              ),
                            ),
                            const Spacer(),
                            ChangeText(current: total, previous: prevTotal),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (income > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: enter(_IncomeSummary(income: income, spent: total)),
                  ),
                ),
              if (pace != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: enter(
                      _PaceSummary(
                        pace: pace,
                        budget: provider.monthlyBudget,
                        expenses: spending,
                      ),
                    ),
                  ),
                ),
              if (provider.monthlyBudget != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: enter(
                      BudgetCard(spent: total, budget: provider.monthlyBudget!),
                    ),
                  ),
                ),
              for (final MapEntry(key: category, value: budget)
                  in provider.categoryBudgets.entries)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: enter(
                      BudgetCard(
                        title: '$category bütçesi',
                        spent: provider.getCategoryTotalForMonth(
                          category,
                          selectedDate.month,
                          selectedDate.year,
                        ),
                        budget: budget,
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: ExpenseChart(
                    monthlySegments: provider.getMonthlyChartSegments(
                      selectedDate.year,
                    ),
                    selectedMonth: selectedDate.month,
                    onMonthProfileTap: (month) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MonthlyProfilePage(
                            month: month,
                            year: selectedDate.year,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // List Section
              if (provider.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (expenses.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: Theme.of(context).disabledColor,
                            )
                            .animate(key: ValueKey('empty-$monthId'))
                            .scale(
                              begin: const Offset(0.6, 0.6),
                              duration: 450.ms,
                              curve: Curves.easeOutBack,
                            )
                            .fadeIn(),
                        const SizedBox(height: 12),
                        const Text('Bu ay henüz kayıt yok'),
                        const SizedBox(height: 4),
                        Text(
                          'Eklemek için + düğmesine dokunun',
                          style: TextStyle(
                            color: Theme.of(context).disabledColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final expense = expenses[index];
                      return KeyedSubtree(
                        key: ValueKey(expense.id),
                        child:
                            ExpenseItem(
                              expense: expense,
                              onDelete: (context) =>
                                  deleteWithUndo(context, expense),
                              onEdit: (context) =>
                                  openEditPage(context, expense),
                            ).entrance(
                              context,
                              index: index,
                              id: '$monthId-${expense.id}',
                            ),
                      );
                    },
                    childCount: expenses.length,
                    // Keeps row state (and its played entrance) when rows
                    // shift, so only new rows animate in.
                    findChildIndexCallback: (key) {
                      final i = expenses.indexWhere(
                        (e) => ValueKey(e.id) == key,
                      );
                      return i < 0 ? null : i;
                    },
                  ),
                ),
              // Keeps the last card clear of the floating button.
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<ExpenseProvider>(
        // GestureDetector rather than tooltip: a tooltip would take the
        // long press.
        builder: (context, provider, child) => Semantics(
          label: 'Kayıt ekle',
          onLongPressHint: 'Hızlı ekle',
          child: GestureDetector(
            onLongPress: () => showQuickAdd(context),
            // Container transform: the button grows into the add page.
            child: OpenContainer(
              transitionDuration: const Duration(milliseconds: 450),
              closedShape: const CircleBorder(),
              closedElevation: 6,
              closedColor: Theme.of(context).colorScheme.primary,
              openColor: Theme.of(context).scaffoldBackgroundColor,
              middleColor: Theme.of(context).scaffoldBackgroundColor,
              openBuilder: (context, _) =>
                  AddExpensePage(initialDate: provider.selectedDate),
              closedBuilder: (context, open) => FloatingActionButton(
                elevation: 0,
                onPressed: open,
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

/// Month's income, spending and what is left, shown once there is income.
class _IncomeSummary extends StatelessWidget {
  final double income;
  final double spent;

  const _IncomeSummary({required this.income, required this.spent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final net = income - spent;
    Widget cell(String label, String value, [Color? color]) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          cell('Gelir', '+${formatMoney(income)}', incomeColor(context)),
          cell('Gider', formatMoney(spent)),
          cell(
            'Net',
            formatMoney(net),
            net < 0 ? Colors.red.shade400 : incomeColor(context),
          ),
        ],
      ),
    );
  }
}

/// Daily average and month-end projection (or, for a finished month, its
/// most expensive day).
class _PaceSummary extends StatelessWidget {
  final MonthPace pace;
  final double? budget;
  final Iterable<Expense> expenses;

  const _PaceSummary({
    required this.pace,
    required this.budget,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7);
    Widget cell(String label, String value, [Color? color]) => Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: muted)),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );

    final projection = pace.projection;
    final over = projection != null && budget != null && projection > budget!;
    final Widget second;
    if (projection != null) {
      second = cell(
        'Ay sonu tahmini',
        formatMoney(projection),
        over ? Colors.red.shade400 : null,
      );
    } else {
      final byDay = <int, double>{};
      for (final e in expenses) {
        byDay[e.date.day] = (byDay[e.date.day] ?? 0) + e.amount;
      }
      final top = byDay.entries.reduce((a, b) => b.value > a.value ? b : a);
      final day = expenses.first.date;
      second = cell(
        'En çok: ${DateFormat('d MMMM').format(DateTime(day.year, day.month, top.key))}',
        formatMoney(top.value),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              cell('Günlük ortalama', formatMoney(pace.dailyAverage)),
              second,
            ],
          ),
          if (over) ...[
            const SizedBox(height: 8),
            Text(
              'Bu hızla bütçe ${formatMoney(projection - budget!)} aşılır',
              style: TextStyle(fontSize: 12, color: Colors.red.shade400),
            ),
          ],
        ],
      ),
    );
  }
}
