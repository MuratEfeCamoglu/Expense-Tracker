import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../utils/planning.dart';
import '../utils/trend.dart';
import '../widgets/app_card.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';

/// Income against spending: the last six months, then where the chosen
/// month's money came from and went to.
class CashFlowPage extends StatefulWidget {
  const CashFlowPage({super.key});

  @override
  State<CashFlowPage> createState() => _CashFlowPageState();
}

class _CashFlowPageState extends State<CashFlowPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final trend = monthlyTrend(provider.expenses, _month, 6);
    final entries = provider.expenses.where(
      (e) => e.date.year == _month.year && e.date.month == _month.month,
    );
    final incomeByCategory = categoryTotals(entries.where((e) => e.isIncome));
    final spendByCategory = categoryTotals(entries.where((e) => !e.isIncome));
    final income = trend.last.income;
    final spent = trend.last.spent;
    final rate = savingsRate(income, spent);
    final monthId = '${_month.year}-${_month.month}';
    var card = 0;
    Widget enter(Widget child) => child.entrance(
      context,
      index: card++,
      id: '$monthId-$card',
      style: EntranceStyle.slide,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Gelir-Gider')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Önceki ay',
                onPressed: () => _shift(-1),
              ),
              SizedBox(
                width: 150,
                child: Text(
                  upperTr(DateFormat('MMMM yyyy').format(_month)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Sonraki ay',
                onPressed: () => _shift(1),
              ),
            ],
          ),
          enter(
            AppCard(
              tint: const Color(0xFF0A84FF),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCell(
                          label: 'Gelir',
                          value: '+${formatMoney(income)}',
                          color: incomeColor(context),
                        ),
                      ),
                      Expanded(
                        child: StatCell(
                          label: 'Gider',
                          value: formatMoney(spent),
                        ),
                      ),
                      Expanded(
                        child: StatCell(
                          label: 'Net',
                          value: formatMoney(income - spent),
                          color: income - spent < 0
                              ? Colors.red.shade400
                              : incomeColor(context),
                        ),
                      ),
                    ],
                  ),
                  if (rate != null) ...[
                    const SizedBox(height: 16),
                    _RateBar(rate: rate),
                  ],
                ],
              ),
            ),
          ),
          const SectionTitle('Son 6 ay'),
          enter(
            AppCard(
              child: Column(
                children: [
                  SizedBox(height: 200, child: _FlowChart(trend: trend)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Dot(color: incomeColor(context), label: 'Gelir'),
                      const SizedBox(width: 20),
                      _Dot(
                        color: Theme.of(context).colorScheme.primary,
                        label: 'Gider',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('Gelir kaynakları'),
          enter(
            _Breakdown(
              key: ValueKey('in-$monthId'),
              items: incomeByCategory,
              total: income,
              empty: 'Bu ay gelir kaydı yok',
            ),
          ),
          const SectionTitle('Gider kategorileri'),
          enter(
            _Breakdown(
              key: ValueKey('out-$monthId'),
              items: spendByCategory,
              total: spent,
              empty: 'Bu ay harcama kaydı yok',
            ),
          ),
        ],
      ),
    );
  }
}

/// How much of the income was kept.
class _RateBar extends StatelessWidget {
  final double rate;

  const _RateBar({required this.rate});

  @override
  Widget build(BuildContext context) {
    final color = rate < 0 ? Colors.red.shade400 : incomeColor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Tasarruf oranı',
              style: TextStyle(fontSize: 12, color: mutedColor(context)),
            ),
            const Spacer(),
            Text(
              '%${(rate * 100).round()}',
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: rate.clamp(0, 1).toDouble(),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: 0.15),
            semanticsLabel: 'Tasarruf oranı',
          ),
        ),
      ],
    );
  }
}

class _FlowChart extends StatelessWidget {
  final List<MonthTotals> trend;

  const _FlowChart({required this.trend});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = incomeColor(context);
    final ink = theme.colorScheme.primary;
    var maxY = 0.0;
    for (final m in trend) {
      if (m.spent > maxY) maxY = m.spent;
      if (m.income > maxY) maxY = m.income;
    }
    if (maxY == 0) maxY = 100;

    BarChartRodData rod(double v, Color c) => BarChartRodData(
      toY: v,
      color: c,
      width: 10,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
    );

    // Bars rise from the baseline on first show, then ease between months.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, grow, _) => BarChart(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: maxY * 1.15,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => theme.cardColor,
              getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                '${rodIndex == 0 ? 'Gelir' : 'Gider'}\n${formatMoney(rod.toY)}',
                TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    DateFormat('MMM').format(trend[value.toInt()].month),
                    style: TextStyle(fontSize: 11, color: mutedColor(context)),
                  ),
                ),
              ),
            ),
          ),
          barGroups: [
            for (final (i, m) in trend.indexed)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  rod(m.income * grow, green),
                  rod(m.spent * grow, ink),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;

  const _Dot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(radius: 5, backgroundColor: color),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

/// Categories with their share of [total].
class _Breakdown extends StatelessWidget {
  final List<({String category, double amount, int color})> items;
  final double total;
  final String empty;

  const _Breakdown({
    super.key,
    required this.items,
    required this.total,
    required this.empty,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return AppCard(
        child: Text(
          empty,
          style: TextStyle(fontSize: 13, color: mutedColor(context)),
        ),
      );
    }
    return AppCard(
      child: Column(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            Row(
              children: [
                CategoryTile(
                  category: item.category,
                  color: item.color,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(item.category, overflow: TextOverflow.ellipsis),
                ),
                Text(
                  '%${(item.amount / total * 100).round()}',
                  style: TextStyle(fontSize: 12, color: mutedColor(context)),
                ),
                const SizedBox(width: 12),
                Text(
                  formatMoney(item.amount),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              // Bars grow in, each a little after the one above.
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: reduceMotion(context) ? null : 0,
                  end: item.amount / total,
                ),
                duration: Duration(milliseconds: 600 + 80 * i.clamp(0, 6)),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 5,
                  color: Color(item.color),
                  backgroundColor: Color(item.color).withValues(alpha: 0.12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
