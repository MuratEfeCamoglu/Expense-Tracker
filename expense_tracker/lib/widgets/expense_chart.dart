import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ExpenseChart extends StatelessWidget {
  final Map<int, List<Map<String, dynamic>>> monthlySegments;
  final Function(int month)? onMonthProfileTap;

  const ExpenseChart({
    super.key,
    required this.monthlySegments,
    this.onMonthProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
      height: 250, // Increased height for buttons
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2,
          minY: 0,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => Colors.blueGrey,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '\$${rod.toY.toStringAsFixed(0)}',
                  const TextStyle(
                    color: Colors.white,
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
                reservedSize: 60,
                getTitlesWidget: (value, meta) {
                  const style = TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  );
                  const labels = [
                    'J',
                    'F',
                    'M',
                    'A',
                    'M',
                    'J',
                    'J',
                    'A',
                    'S',
                    'O',
                    'N',
                    'D',
                  ];
                  final index = value.toInt() - 1;
                  if (index >= 0 && index < 12) {
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(labels[index], style: style),
                          const SizedBox(height: 2),
                          InkWell(
                            onTap: () {
                              if (onMonthProfileTap != null) {
                                onMonthProfileTap!(index + 1);
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? Colors.grey[800]
                                    : Colors.grey[200],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.remove_red_eye,
                                size: 14,
                                color: isDarkMode
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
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
                    color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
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
