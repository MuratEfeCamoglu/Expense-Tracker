import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/format.dart';

class ExpenseChart extends StatelessWidget {
  final Map<int, List<Map<String, dynamic>>> monthlySegments;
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
    final track = isDarkMode ? Colors.grey[800] : Colors.grey[200];

    // Find max value for Y-axis normalization
    double maxY = 0;
    monthlySegments.forEach((month, segments) {
      double total = segments.fold(
        0,
        (sum, item) => sum + (item['amount'] as double),
      );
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
                    axisSide: meta.axisSide,
                    space: 6,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onMonthProfileTap?.call(month),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          DateFormat('MMM').format(DateTime(2000, month)),
                          style: TextStyle(
                            color: selected ? ink : Colors.grey,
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

            for (var segment in segments) {
              final amount = segment['amount'] as double;
              final colorValue = segment['color'] as int;
              final color = Color(colorValue);

              stackItems.add(
                BarChartRodStackItem(currentY, currentY + amount, color),
              );
              currentY += amount;
            }

            return BarChartGroupData(
              x: month,
              barRods: [
                BarChartRodData(
                  toY: currentY,
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                  rodStackItems: stackItems,
                  color: Colors.transparent,
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY * 1.2,
                    color: month == selectedMonth
                        ? ink.withValues(alpha: 0.12)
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
