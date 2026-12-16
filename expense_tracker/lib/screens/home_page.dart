import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../models/expense.dart';
import '../utils/format.dart';
import '../utils/trend.dart';
import '../widgets/app_card.dart';
import '../widgets/budget_card.dart';
import '../widgets/change_text.dart';
import '../widgets/expense_chart.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';

import 'expense_search.dart';
import 'monthly_profile_page.dart';
import 'settings_page.dart';
import 'trend_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<ExpenseProvider>(
        builder: (context, provider, child) {
          final selectedDate = provider.selectedDate;
          final expenses = provider.currentMonthEntries;
          final indexById = {for (final (i, e) in expenses.indexed) e.id: i};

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
              // Fixed-height bar: nothing scales or collapses, so the month
              // switcher never collides with the icons or overflows.
              SliverAppBar(
                pinned: true,
                centerTitle: true,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Ayarlar',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  ),
                ),
                title: _MonthSwitcher(
                  date: selectedDate,
                  onChanged: provider.updateSelectedMonth,
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.insights_outlined),
                    tooltip: 'Analiz',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TrendPage()),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: 'Ara',
                    onPressed: () => showSearch(
                      context: context,
                      delegate: ExpenseSearchDelegate(),
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 8, 25, 8),
                  child: _MonthTotal(total: total, previous: prevTotal),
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
                    findChildIndexCallback: (key) =>
                        key is ValueKey<int?> ? indexById[key.value] : null,
                  ),
                ),
              // Keeps the last card clear of the tab bar.
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 24 + MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Compact previous/next month control that fits the toolbar.
class _MonthSwitcher extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  const _MonthSwitcher({required this.date, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget arrow(IconData icon, String tip, int delta) => IconButton(
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20),
      onPressed: () => onChanged(DateTime(date.year, date.month + delta)),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        arrow(Icons.chevron_left_rounded, 'Önceki ay', -1),
        Flexible(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: FittedBox(
              key: ValueKey('${date.year}-${date.month}'),
              fit: BoxFit.scaleDown,
              child: Text(
                upperTr(DateFormat('MMMM yyyy').format(date)),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
        arrow(Icons.chevron_right_rounded, 'Sonraki ay', 1),
      ],
    );
  }
}

/// The month's spending, sized to fit, with the change from last month.
class _MonthTotal extends StatelessWidget {
  final double total;
  final double previous;

  const _MonthTotal({required this.total, required this.previous});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Bu ay harcanan',
          style: TextStyle(fontSize: 13, color: mutedColor(context)),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoney(
            total,
            style: TextStyle(
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        if (previous > 0) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Geçen aya göre ',
                style: TextStyle(fontSize: 12, color: mutedColor(context)),
              ),
              ChangeText(current: total, previous: previous),
            ],
          ),
        ],
      ],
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
      decoration: cardDecoration(context),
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
      decoration: cardDecoration(context),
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
