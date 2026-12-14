import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../utils/format.dart';

class ExpenseChart extends StatelessWidget {
  final Map<int, List<({int color, double amount})>> monthlySegments;
  final Function(int month)? onMonthProfileTap;
  final int? selectedMonth;

  const ExpenseChart({
    super.key,
    required this.monthlySegments,
    this.selectedMonth,
    this.onMonthProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ink = Theme.of(context).colorScheme.primary;
    final accent = Theme.of(context).colorScheme.secondary;
    final track = isDarkMode ? Colors.grey[850] : Colors.grey[200];

    // Find max value for Y-axis normalization
    double maxY = 0;
    monthlySegments.forEach((month, segments) {
      double total = segments.fold(0, (sum, item) => sum + item.amount);
      if (total > maxY) maxY = total;
    });
    if (maxY == 0) maxY = 100;

    return SizedBox(
      height: 230,
      child: BarChart(
        // Bars ease to new heights when entries or the year change.
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: maxY * 1.2,
          minY: 0,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchCallback: (event, response) {
              final spot = response?.spot;
              if (event is FlTapUpEvent && spot != null) {
                onMonthProfileTap?.call(spot.touchedBarGroup.x);
              }
            },
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => ink,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  formatMoney(rod.toY),
                  TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (value, meta) {
                  final month = value.toInt();
                  if (month < 1 || month > 12) return const SizedBox.shrink();
                  final selected = month == selectedMonth;
                  return SideTitleWidget(
                    meta: meta,
                    space: 6,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onMonthProfileTap?.call(month),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          DateFormat('MMM').format(DateTime(2000, month)),
                          style: TextStyle(
                            color: selected ? accent : Colors.grey,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(12, (index) {
            final month = index + 1;
            final segments = monthlySegments[month] ?? [];

            // Stack items
            List<BarChartRodStackItem> stackItems = [];
            double currentY = 0;

            for (final (:color, :amount) in segments) {
              stackItems.add(
                BarChartRodStackItem(currentY, currentY + amount, Color(color)),
              );
              currentY += amount;
            }

            return BarChartGroupData(
              x: month,
              barRods: [
                BarChartRodData(
                  toY: currentY,
                  width: 16,
                  // Rounded tops, flat on the baseline.
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  rodStackItems: stackItems,
                  color: Colors.transparent,
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY * 1.2,
                    color: month == selectedMonth
                        ? accent.withValues(alpha: isDarkMode ? 0.22 : 0.12)
                        : track,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
