import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../screens/add_expense_page.dart';
import '../utils/format.dart';
import 'expense_item.dart';
import 'motion.dart';

/// Opened by long-pressing the add button: re-adds a recent entry, dated
/// now, in one tap.
Future<void> showQuickAdd(BuildContext context) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  builder: (_) => const _QuickAddSheet(),
);

class _QuickAddSheet extends StatelessWidget {
  const _QuickAddSheet();

  @override
  Widget build(BuildContext context) {
    final recent = context.watch<ExpenseProvider>().recentTemplates();
    final muted = Theme.of(context).disabledColor;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Hızlı ekle',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(
                'Eklediğin kayıtlar burada çıkar; tek dokunuşla '
                'bugünün tarihiyle tekrar eklenir.',
                style: TextStyle(color: muted),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(
                'Bugünün tarihiyle tekrar ekle',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
          for (final e in recent)
            ListTile(
              leading: CategoryTile(
                category: e.category,
                color: e.color,
                size: 36,
              ),
              title: Text(e.category),
              trailing: Text(
                '${e.isIncome ? '+' : ''}${formatMoney(e.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: e.isIncome ? incomeColor(context) : null,
                ),
              ),
              onTap: () => _repeat(context, e),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.remove_circle_outline),
            title: const Text('Yeni harcama'),
            onTap: () => _open(context, income: false),
          ),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('Yeni gelir'),
            onTap: () => _open(context, income: true),
          ),
        ],
      ),
    );
  }

  Future<void> _repeat(BuildContext context, Expense template) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    final added = await provider.repeatEntry(template);
    HapticFeedback.mediumImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        successSnackBar(
          '${added.category} ${formatMoney(added.amount)} eklendi',
          action: SnackBarAction(
            label: 'Geri al',
            onPressed: () => provider.deleteExpense(added.id!),
          ),
        ),
      );
  }

  void _open(BuildContext context, {required bool income}) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => AddExpensePage(initialIsIncome: income),
      ),
    );
  }
}
