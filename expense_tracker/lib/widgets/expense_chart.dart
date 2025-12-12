import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ExpenseChart extends StatelessWidget {
  final Map<int, double> monthlyTotals;

  const ExpenseChart({super.key, required this.monthlyTotals});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final barColor = isDarkMode ? Colors.white : Colors.grey[800];
    final activeBarColor = isDarkMode ? Colors.grey[400] : Colors.black;
    final currentMonth = DateTime.now().month;

    // Find max value for Y-axis normalization
    double maxY = 0;
    monthlyTotals.forEach((key, value) {
      if (value > maxY) maxY = value;
    });
    if (maxY == 0) maxY = 100; // Default if empty

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2, // Add some headroom
          minY: 0,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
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
                  String text;
                  switch (value.toInt()) {
                    case 1:
                      text = 'J';
                      break;
                    case 2:
                      text = 'F';
                      break;
                    case 3:
                      text = 'M';
                      break;
                    case 4:
                      text = 'A';
                      break;
                    case 5:
                      text = 'M';
                      break;
                    case 6:
                      text = 'J';
                      break;
                    case 7:
                      text = 'J';
                      break;
                    case 8:
                      text = 'A';
                      break;
                    case 9:
                      text = 'S';
                      break;
                    case 10:
                      text = 'O';
                      break;
                    case 11:
                      text = 'N';
                      break;
                    case 12:
                      text = 'D';
                      break;
                    default:
                      return Container();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(text, style: style),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(12, (index) {
            int month = index + 1;
            double amount = monthlyTotals[month] ?? 0;
            return BarChartGroupData(
              x: month,
              barRods: [
                BarChartRodData(
                  toY: amount,
                  color: month == currentMonth ? activeBarColor : barColor,
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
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
