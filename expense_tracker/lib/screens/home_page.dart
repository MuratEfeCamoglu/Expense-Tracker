import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../widgets/budget_card.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/expense_chart.dart';
import '../widgets/expense_item.dart';

import 'add_expense_page.dart';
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
          final expenses = provider.currentMonthExpenses;

          // Sort by date desc
          expenses.sort((a, b) => b.date.compareTo(a.date));

          double total = expenses.fold(0, (sum, item) => sum + item.amount);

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
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: true,
                  titlePadding: const EdgeInsets.only(bottom: 16),
                  title: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatMoney(total),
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
                          Text(
                            DateFormat(
                              'MMMM yyyy',
                            ).format(selectedDate).toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.color,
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

              if (provider.monthlyBudget != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                    child: BudgetCard(
                      spent: total,
                      budget: provider.monthlyBudget!,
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
                        ),
                        const SizedBox(height: 12),
                        const Text('Bu ay henüz harcama yok'),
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
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final expense = expenses[index];
                    return ExpenseItem(
                      expense: expense,
                      onDelete: (context) async {
                        final messenger = ScaffoldMessenger.of(context);
                        await provider.deleteExpense(expense.id!);
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('"${expense.category}" silindi'),
                              action: SnackBarAction(
                                label: 'Geri al',
                                // Re-inserts with the same id.
                                onPressed: () => provider.addExpense(expense),
                              ),
                            ),
                          );
                      },
                      onEdit: (context) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AddExpensePage(expenseToEdit: expense),
                          ),
                        );
                      },
                    );
                  }, childCount: expenses.length),
                ),
              // Keeps the last card clear of the floating button.
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<ExpenseProvider>(
        builder: (context, provider, child) => FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AddExpensePage(initialDate: provider.selectedDate),
              ),
            );
          },
          tooltip: 'Harcama ekle',
          child: const Icon(Icons.add),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
