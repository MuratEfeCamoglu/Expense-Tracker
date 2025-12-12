import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ExpenseChart extends StatelessWidget {
  final Map<int, List<Map<String, dynamic>>> monthlySegments;

  const ExpenseChart({super.key, required this.monthlySegments});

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
      height: 200,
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
                      child: Text(labels[index], style: style),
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

            // Calculate total for background rod reference (though we use MaxY)
            // Create stack items
            List<BarChartRodStackItem> stackItems = [];
            double currentY = 0;

            // Sort segments by amount descending for better visual or just iterate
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
                  toY: currentY, // Total height
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                  rodStackItems: stackItems,
                  color: Colors
                      .transparent, // Base color transparent as stack covers it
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
