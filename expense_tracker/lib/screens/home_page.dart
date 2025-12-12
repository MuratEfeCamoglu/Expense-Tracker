import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/expense_chart.dart';
import '../widgets/expense_item.dart';
import 'add_expense_page.dart';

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
          final currentMonth = DateTime.now().month;
          final currentYear = DateTime.now().year;
          final total = provider.getTotalForMonth(currentMonth, currentYear);
          final monthlyExpenses = provider.getExpensesByMonth(
            currentMonth,
            currentYear,
          );

          // Sort by date desc
          monthlyExpenses.sort((a, b) => b.date.compareTo(a.date));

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
                        '\$${total.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).appBarTheme.titleTextStyle?.color,
                          fontWeight: FontWeight.bold,
                          fontSize:
                              24, // Keep it relatively small for the appbar title
                        ),
                      ),
                      Text(
                        DateFormat('MMM').format(DateTime.now()).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Chart Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: ExpenseChart(
                    monthlyTotals: provider.getMonthlyTotals(currentYear),
                  ),
                ),
              ),

              // List Section
              if (provider.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (monthlyExpenses.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: Text('No expenses this month')),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final expense = monthlyExpenses[index];
                    return ExpenseItem(
                      expense: expense,
                      onDelete: (context) =>
                          provider.deleteExpense(expense.id!),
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
                  }, childCount: monthlyExpenses.length),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddExpensePage()),
          );
        },
        backgroundColor: Colors.black,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
