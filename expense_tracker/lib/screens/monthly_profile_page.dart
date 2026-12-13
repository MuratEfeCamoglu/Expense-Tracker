import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../utils/comparison.dart';
import '../utils/format.dart';
import '../widgets/change_text.dart';
import '../widgets/expense_item.dart';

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

  /// Shows which way a two-way sort currently points.
  String _arrow(String label, SortOption down, SortOption up) {
    if (_currentSort == down) return '$label ↓';
    if (_currentSort == up) return '$label ↑';
    return label;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ExpenseProvider>(context);
    final expenses = provider.getExpensesByMonth(widget.month, widget.year);
    final monthDate = DateTime(widget.year, widget.month);
    final prevDate = DateTime(widget.year, widget.month - 1);
    final prevByCategory = totalsByCategory(
      provider.getExpensesByMonth(prevDate.month, prevDate.year),
    );
    final prevTotal = prevByCategory.values.fold(0.0, (a, b) => a + b);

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

    // Same category can appear under several colors; compare by name.
    final categoryTotals = totalsByCategory(expenses);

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
      appBar: AppBar(title: Text(DateFormat('MMMM yyyy').format(monthDate))),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Harcama Dağılımı',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            if (prevTotal > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Geçen aya göre  ',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).disabledColor,
                      ),
                    ),
                    ChangeText(current: totalMonthAmount, previous: prevTotal),
                  ],
                ),
              ),

            // Pie Chart
            if (expenses.isEmpty)
              const SizedBox(
                height: 200,
                child: Center(child: Text('Bu ay henüz harcama yok')),
              )
            else
              SizedBox(
                height: 250,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Toplam',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                        Text(
                          formatMoney(totalMonthAmount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 56,
                        sections: categoryList.map((data) {
                          final amount = data['amount'] as double;
                          final percentage = (amount / totalMonthAmount) * 100;
                          return PieChartSectionData(
                            color: Color(data['color']),
                            value: amount,
                            title:
                                '%${percentage.toStringAsFixed(1).replaceAll('.', ',')}',
                            radius: 64,
                            showTitle: percentage >= 5,
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            badgeWidget: _Badge(data['name'], percentage),
                            badgePositionPercentageOffset: 1.25,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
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
                    label: _arrow(
                      'Tarih',
                      SortOption.dateNewest,
                      SortOption.dateOldest,
                    ),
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
                    label: 'Renk',
                    isSelected: _currentSort == SortOption.color,
                    onTap: () =>
                        setState(() => _currentSort = SortOption.color),
                  ),
                  const SizedBox(width: 8),
                  _FilterButton(
                    label: _arrow('İsim', SortOption.nameAZ, SortOption.nameZA),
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
                    label: _arrow(
                      'Tutar',
                      SortOption.amountHigh,
                      SortOption.amountLow,
                    ),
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
                  leading: CategoryTile(
                    category: data['name'] as String,
                    color: data['color'] as int,
                    size: 36,
                  ),
                  title: Text(data['name']),
                  subtitle: Text(
                    '${(data['expenses'] as List).length} harcama · '
                    '%${percentage.toStringAsFixed(1).replaceAll('.', ',')}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatMoney(data['amount'] as double),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (prevByCategory[data['name']] case final prev?)
                        ChangeText(
                          current: categoryTotals[data['name']]!,
                          previous: prev,
                          fontSize: 11,
                        )
                      else if (prevTotal > 0)
                        Text(
                          'Yeni',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).disabledColor,
                          ),
                        ),
                    ],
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
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final double percentage;

  const _Badge(this.text, this.percentage);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)],
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurface),
      ),
    );
  }
}
