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
    final provider = context.watch<ExpenseProvider>();
    final expenses = provider.getExpensesByMonth(widget.month, widget.year);
    final monthDate = DateTime(widget.year, widget.month);
    final prevDate = DateTime(widget.year, widget.month - 1);
    final prevByCategory = totalsByCategory(
      provider.getExpensesByMonth(prevDate.month, prevDate.year),
    );
    final prevTotal = prevByCategory.values.fold(0.0, (a, b) => a + b);

    // Group expenses by category (name + color) for the chart and list.
    final groups = <(String, int), _CategoryGroup>{};
    for (final e in expenses) {
      groups
          .putIfAbsent((
            e.category,
            e.color,
          ), () => _CategoryGroup(e.category, e.color))
          .expenses
          .add(e);
    }
    final totalMonthAmount = expenses.fold(0.0, (sum, e) => sum + e.amount);

    // Same category can appear under several colors; compare by name.
    final categoryTotals = totalsByCategory(expenses);

    final categoryList = groups.values.toList()
      ..sort(
        (a, b) => switch (_currentSort) {
          SortOption.dateNewest => b.lastDate.compareTo(a.lastDate),
          SortOption.dateOldest => a.lastDate.compareTo(b.lastDate),
          SortOption.color => a.color.compareTo(b.color),
          SortOption.nameAZ => a.name.compareTo(b.name),
          SortOption.nameZA => b.name.compareTo(a.name),
          SortOption.amountHigh => b.amount.compareTo(a.amount),
          SortOption.amountLow => a.amount.compareTo(b.amount),
        },
      );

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
                          final amount = data.amount;
                          final percentage = (amount / totalMonthAmount) * 100;
                          return PieChartSectionData(
                            color: Color(data.color),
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
                            badgeWidget: _Badge(data.name, percentage),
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
                final percentage = (data.amount / totalMonthAmount) * 100;
                return ListTile(
                  leading: CategoryTile(
                    category: data.name,
                    color: data.color,
                    size: 36,
                  ),
                  title: Text(data.name),
                  subtitle: Text(
                    '${data.expenses.length} harcama · '
                    '%${percentage.toStringAsFixed(1).replaceAll('.', ',')}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatMoney(data.amount),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (prevByCategory[data.name] case final prev?)
                        ChangeText(
                          current: categoryTotals[data.name]!,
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

/// Expenses of one category name and color within the month.
class _CategoryGroup {
  final String name;
  final int color;
  final expenses = <Expense>[];

  _CategoryGroup(this.name, this.color);

  double get amount => expenses.fold(0, (sum, e) => sum + e.amount);

  DateTime get lastDate =>
      expenses.map((e) => e.date).reduce((a, b) => a.isAfter(b) ? a : b);
}
