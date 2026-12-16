import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../utils/planning.dart';
import '../widgets/app_card.dart';
import '../widgets/budget_card.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';
import '../widgets/spending_calendar.dart';
import 'category_budgets_page.dart';
import 'recurring_page.dart';
import 'settings_page.dart';

/// The running month against expected income, budget and savings goals.
class PlanningPage extends StatelessWidget {
  const PlanningPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final now = DateTime.now();
    final shown = provider.selectedDate;
    final plan = monthPlan(
      entries: provider.entriesForMonth(now.month, now.year),
      month: now,
      now: now,
      expectedIncome: provider.expectedIncome,
      budget: provider.monthlyBudget,
    );
    final upcoming = upcomingRecurring(provider.recurringRules, now);
    final goalsNeed = provider.savingsGoals.fold<double>(
      0,
      (sum, g) => sum + (g.monthlyNeeded(now) ?? 0),
    );
    final daily = plan.dailyAllowance;
    final remaining = plan.remaining;
    var card = 0;
    Widget enter(Widget child) =>
        child.entrance(context, index: card++, style: EntranceStyle.pop);

    Future<void> editAmount(
      String title,
      double? initial,
      Future<void> Function(double?) save,
    ) async {
      final result = await showDialog<({double? value})>(
        context: context,
        builder: (_) => BudgetDialog(title: title, initial: initial),
      );
      if (result != null) await save(result.value);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Planlama')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          enter(
            AppCard(
              tint: const Color(0xFF5E5CE6),
              child: Column(
                children: [
                  Text(
                    upperTr(DateFormat('MMMM yyyy').format(now)),
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                      color: mutedColor(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bugünden itibaren günlük',
                    style: TextStyle(color: mutedColor(context)),
                  ),
                  const SizedBox(height: 4),
                  if (daily == null)
                    Text(
                      'Bütçe ya da beklenen gelir girin',
                      style: TextStyle(color: mutedColor(context)),
                    )
                  else
                    AnimatedMoney(
                      daily,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: daily == 0 ? Colors.red.shade400 : null,
                      ),
                    ),
                  if (remaining != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      remaining < 0
                          ? '${formatMoney(-remaining)} aşıldı'
                          : '${formatMoney(remaining)} kaldı · '
                                '${plan.daysLeft} gün',
                      style: TextStyle(
                        fontSize: 13,
                        color: remaining < 0 ? Colors.red.shade400 : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SectionTitle('Bu ayın planı'),
          enter(
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _PlanRow(
                    icon: Icons.trending_up,
                    label: 'Beklenen gelir',
                    value: provider.expectedIncome,
                    color: incomeColor(context),
                    onTap: () => editAmount(
                      'Beklenen aylık gelir',
                      provider.expectedIncome,
                      provider.setExpectedIncome,
                    ),
                  ),
                  _PlanRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Aylık bütçe',
                    value: provider.monthlyBudget,
                    onTap: () => editAmount(
                      'Aylık bütçe',
                      provider.monthlyBudget,
                      provider.setMonthlyBudget,
                    ),
                  ),
                  _PlanRow(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Harcanan',
                    value: plan.spent,
                  ),
                  _PlanRow(
                    icon: Icons.savings_outlined,
                    label: 'Planlanan tasarruf',
                    value: plan.plannedSavings,
                    color: (plan.plannedSavings ?? 0) < 0
                        ? Colors.red.shade400
                        : incomeColor(context),
                  ),
                ],
              ),
            ),
          ),
          if (goalsNeed > 0) ...[
            const SizedBox(height: 12),
            enter(
              _GoalsNeedCard(need: goalsNeed, planned: plan.plannedSavings),
            ),
          ],
          // Follows the month picked on the home page.
          SectionTitle(
            'Harcama takvimi',
            trailing: Text(
              DateFormat('MMMM yyyy').format(shown),
              style: TextStyle(fontSize: 13, color: mutedColor(context)),
            ),
          ),
          enter(
            SpendingCalendar(
              month: shown,
              days: dailySpending(
                provider.entriesForMonth(shown.month, shown.year),
                shown,
              ),
            ),
          ),
          SectionTitle(
            'Yaklaşan ödemeler',
            trailing: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RecurringPage()),
              ),
              child: const Text('Yönet'),
            ),
          ),
          if (upcoming.isEmpty)
            enter(
              AppCard(
                child: Text(
                  'Bu ay eklenecek tekrarlayan kayıt yok. Kira, fatura ya da '
                  'maaş gibi kayıtları eklerken "Her ay tekrarla"yı seçin.',
                  style: TextStyle(fontSize: 13, color: mutedColor(context)),
                ),
              ),
            )
          else
            enter(
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final (:rule, :date) in upcoming)
                      ListTile(
                        leading: CategoryTile(
                          category: rule.category,
                          color: rule.color,
                          size: 36,
                        ),
                        title: Text(rule.category),
                        subtitle: Text(DateFormat('d MMMM, EEEE').format(date)),
                        trailing: Text(
                          '${rule.isIncome ? '+' : '−'}${formatMoney(rule.amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: rule.isIncome ? incomeColor(context) : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          SectionTitle(
            'Kategori bütçeleri',
            trailing: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoryBudgetsPage()),
              ),
              child: const Text('Düzenle'),
            ),
          ),
          if (provider.categoryBudgets.isEmpty)
            enter(
              AppCard(
                child: Text(
                  'Market, ulaşım gibi kategorilere aylık sınır koyarak '
                  'nerede fazla harcadığınızı görün.',
                  style: TextStyle(fontSize: 13, color: mutedColor(context)),
                ),
              ),
            )
          else
            for (final MapEntry(key: category, value: budget)
                in provider.categoryBudgets.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: enter(
                  BudgetCard(
                    title: category,
                    spent: provider.getCategoryTotalForMonth(
                      category,
                      now.month,
                      now.year,
                    ),
                    budget: budget,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double? value;
  final Color? color;
  final VoidCallback? onTap;

  const _PlanRow({
    required this.icon,
    required this.label,
    required this.value,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value == null ? 'Belirle' : formatMoney(value!),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: value == null ? mutedColor(context) : color,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: mutedColor(context)),
          ],
        ],
      ),
    );
  }
}

/// What the savings goals ask for this month against the planned savings.
class _GoalsNeedCard extends StatelessWidget {
  final double need;
  final double? planned;

  const _GoalsNeedCard({required this.need, required this.planned});

  @override
  Widget build(BuildContext context) {
    final short = planned != null && planned! < need;
    final color = short ? Colors.orange.shade700 : incomeColor(context);
    return AppCard(
      child: Row(
        children: [
          Icon(short ? Icons.warning_amber_rounded : Icons.flag, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              planned == null
                  ? 'Hedefleriniz için bu ay ${formatMoney(need)} '
                        'biriktirmeniz gerekiyor.'
                  : short
                  ? 'Hedefler bu ay ${formatMoney(need)} istiyor; plan '
                        '${formatMoney(planned!)} bırakıyor.'
                  : 'Plan, hedeflerin bu ay istediği ${formatMoney(need)} '
                        'tutarı karşılıyor.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
