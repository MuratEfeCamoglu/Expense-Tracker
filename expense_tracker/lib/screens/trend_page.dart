import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../utils/trend.dart';
import '../widgets/change_text.dart';
import '../widgets/expense_item.dart';

/// Line chart of spending (and income, if any) over the last 6 or 12 months.
class TrendPage extends StatefulWidget {
  const TrendPage({super.key});

  @override
  State<TrendPage> createState() => _TrendPageState();
}

class _TrendPageState extends State<TrendPage> {
  int _months = 6;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);
    final trend = monthlyTrend(provider.expenses, DateTime.now(), _months);
    final hasIncome = trend.any((m) => m.income > 0);
    final average =
        trend.fold<double>(0, (sum, m) => sum + m.spent) / trend.length;
    final muted = theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7);

    return Scaffold(
      appBar: AppBar(title: const Text('Analiz')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 6, label: Text('6 ay')),
              ButtonSegment(value: 12, label: Text('12 ay')),
            ],
            selected: {_months},
            onSelectionChanged: (v) => setState(() => _months = v.single),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Aylık ortalama', style: TextStyle(color: muted)),
              const Spacer(),
              Text(
                formatMoney(average),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 240,
            child: _TrendChart(
              trend: trend,
              average: average,
              showIncome: hasIncome,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            children: [
              _Legend(color: theme.colorScheme.primary, label: 'Gider'),
              if (hasIncome)
                _Legend(color: incomeColor(context), label: 'Gelir'),
              _Legend(
                color: muted ?? Colors.grey,
                label: 'Ortalama',
                dashed: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final (i, m) in trend.indexed.toList().reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DateFormat('MMMM y').format(m.month)),
              subtitle: hasIncome
                  ? Text(
                      'Gelir ${formatMoney(m.income)}',
                      style: TextStyle(color: muted),
                    )
                  : null,
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(m.spent),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (i > 0)
                    ChangeText(
                      current: m.spent,
                      previous: trend[i - 1].spent,
                      fontSize: 12,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  final List<MonthTotals> trend;
  final double average;
  final bool showIncome;

  const _TrendChart({
    required this.trend,
    required this.average,
    required this.showIncome,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.primary;
    final green = incomeColor(context);
    final muted = theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6);
    var maxY = 0.0;
    for (final m in trend) {
      if (m.spent > maxY) maxY = m.spent;
      if (showIncome && m.income > maxY) maxY = m.income;
    }
    if (maxY == 0) maxY = 100;

    LineChartBarData line(
      List<double> values,
      Color color, {
      bool fill = false,
    }) => LineChartBarData(
      spots: [for (final (i, v) in values.indexed) FlSpot(i.toDouble(), v)],
      color: color,
      barWidth: 3,
      isCurved: true,
      preventCurveOverShooting: true,
      dotData: FlDotData(show: trend.length <= 6),
      belowBarData: BarAreaData(
        show: fill,
        color: color.withValues(alpha: 0.12),
      ),
    );

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY * 1.15,
        minX: 0,
        maxX: (trend.length - 1).toDouble(),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: average,
              color: muted,
              strokeWidth: 1,
              dashArray: [6, 4],
            ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i != value || i < 0 || i >= trend.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    DateFormat('MMM').format(trend[i].month),
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => theme.colorScheme.inverseSurface,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  formatMoney(s.y),
                  TextStyle(
                    color: theme.colorScheme.onInverseSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
        lineBarsData: [
          line([for (final m in trend) m.spent], ink, fill: true),
          if (showIncome) line([for (final m in trend) m.income], green),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;

  const _Legend({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: dashed ? 2 : 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}
