import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';

enum SortOption {
  dateNewest,
  dateOldest,
  color,
  nameAZ,
  nameZA,
  amountHigh,
  amountLow,
}

class MonthlyProfilePage extends StatefulWidget {
  final int month;
  final int year;

  const MonthlyProfilePage({
    super.key,
    required this.month,
    required this.year,
  });

  @override
  State<MonthlyProfilePage> createState() => _MonthlyProfilePageState();
}

class _MonthlyProfilePageState extends State<MonthlyProfilePage> {
  SortOption _currentSort = SortOption.dateNewest;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ExpenseProvider>(context);
    final expenses = provider.getExpensesByMonth(widget.month, widget.year);
    final monthDate = DateTime(widget.year, widget.month);

    // Group expenses by category (name + color) for the chart and list
    final Map<String, Map<String, dynamic>> categoryGroups = {};
    double totalMonthAmount = 0;

    for (var expense in expenses) {
      final key = '${expense.category}_${expense.color}';
      if (!categoryGroups.containsKey(key)) {
        categoryGroups[key] = {
          'name': expense.category,
          'color': expense.color,
          'amount': 0.0,
          'expenses': <Expense>[],
        };
      }
      categoryGroups[key]!['amount'] += expense.amount;
      (categoryGroups[key]!['expenses'] as List<Expense>).add(expense);
      totalMonthAmount += expense.amount;
    }

    // Convert to list for sorting
    List<Map<String, dynamic>> categoryList = categoryGroups.values.toList();

    // Sorting Logic
    categoryList.sort((a, b) {
      switch (_currentSort) {
        case SortOption.dateNewest:
          // Sort functionality for categories based on latest expense date?
          // Or just standard list sorting?
          // The prompt says "Tarihe göre sırala" (Sort by Date).
          // For a category list, this is ambiguous. I'll stick to sorting the LIST of categories.
          // Wait, sorting by DATE for CATEGORIES usually means "Latest Activity".
          final lastDateA = (a['expenses'] as List<Expense>)
              .map((e) => e.date)
              .reduce((v, e) => v.isAfter(e) ? v : e);
          final lastDateB = (b['expenses'] as List<Expense>)
              .map((e) => e.date)
              .reduce((v, e) => v.isAfter(e) ? v : e);
          return lastDateB.compareTo(lastDateA);
        case SortOption.dateOldest:
          final lastDateA = (a['expenses'] as List<Expense>)
              .map((e) => e.date)
              .reduce((v, e) => v.isAfter(e) ? v : e);
          final lastDateB = (b['expenses'] as List<Expense>)
              .map((e) => e.date)
              .reduce((v, e) => v.isAfter(e) ? v : e);
          return lastDateA.compareTo(lastDateB);

        case SortOption.color:
          return (a['color'] as int).compareTo(b['color'] as int);
        case SortOption.nameAZ:
          return (a['name'] as String).compareTo(b['name'] as String);
        case SortOption.nameZA:
          return (b['name'] as String).compareTo(a['name'] as String);
        case SortOption.amountHigh:
          return (b['amount'] as double).compareTo(a['amount'] as double);
        case SortOption.amountLow:
          return (a['amount'] as double).compareTo(b['amount'] as double);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('${DateFormat('MMMM yyyy').format(monthDate)} Profile'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Monthly Spending Profile',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),

            // Pie Chart
            if (expenses.isEmpty)
              const SizedBox(
                height: 200,
                child: Center(child: Text('No expenses this month')),
              )
            else
              SizedBox(
                height: 250,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                    sections: categoryList.map((data) {
                      final amount = data['amount'] as double;
                      final percentage = (amount / totalMonthAmount) * 100;
                      return PieChartSectionData(
                        color: Color(data['color']),
                        value: amount,
                        title: '${percentage.toStringAsFixed(1)}%',
                        radius: 80,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        badgeWidget: _Badge(data['name'], percentage),
                        badgePositionPercentageOffset: 1.2,
                      );
                    }).toList(),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Filter Section
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _FilterButton(
                    label: 'Date',
                    isSelected:
                        _currentSort == SortOption.dateNewest ||
                        _currentSort == SortOption.dateOldest,
                    onTap: () {
                      setState(() {
                        _currentSort = _currentSort == SortOption.dateNewest
                            ? SortOption.dateOldest
                            : SortOption.dateNewest;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterButton(
                    label: 'Color',
                    isSelected: _currentSort == SortOption.color,
                    onTap: () =>
                        setState(() => _currentSort = SortOption.color),
                  ),
                  const SizedBox(width: 8),
                  _FilterButton(
                    label: 'Name',
                    isSelected:
                        _currentSort == SortOption.nameAZ ||
                        _currentSort == SortOption.nameZA,
                    onTap: () {
                      setState(() {
                        _currentSort = _currentSort == SortOption.nameAZ
                            ? SortOption.nameZA
                            : SortOption.nameAZ;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterButton(
                    label: 'Amount',
                    isSelected:
                        _currentSort == SortOption.amountHigh ||
                        _currentSort == SortOption.amountLow,
                    onTap: () {
                      setState(() {
                        _currentSort = _currentSort == SortOption.amountHigh
                            ? SortOption.amountLow
                            : SortOption.amountHigh;
                      });
                    },
                  ),
                ],
              ),
            ),

            const Divider(height: 30),

            // List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categoryList.length,
              itemBuilder: (context, index) {
                final data = categoryList[index];
                final percentage =
                    ((data['amount'] as double) / totalMonthAmount) * 100;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(data['color']),
                    radius: 8,
                  ),
                  title: Text(data['name']),
                  trailing: Text(
                    '%${percentage.toStringAsFixed(1)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      backgroundColor: isSelected ? Colors.black : Colors.grey[200],
      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
      onPressed: onTap,
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final double percentage;

  const _Badge(this.text, this.percentage);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)],
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10, color: Colors.black),
      ),
    );
  }
}
