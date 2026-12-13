import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/recurring.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../widgets/expense_item.dart';

/// Lists monthly repeating entries; each can be stopped.
class RecurringPage extends StatelessWidget {
  const RecurringPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final rules = provider.recurringRules;

    return Scaffold(
      appBar: AppBar(title: const Text('Tekrarlayan kayıtlar')),
      body: rules.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Kayıt eklerken "Her ay tekrarla"yı açın; '
                  'kira, abonelik gibi kayıtlar her ay otomatik eklenir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).disabledColor),
                ),
              ),
            )
          : ListView(
              children: [
                for (final rule in rules)
                  ListTile(
                    leading: CategoryTile(
                      category: rule.category,
                      color: rule.color,
                      size: 36,
                    ),
                    title: Text(rule.category),
                    subtitle: Text(
                      'Her ayın ${rule.day}. günü · sonraki: '
                      '${DateFormat('d MMMM y').format(rule.next)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${rule.isIncome ? '+' : ''}${formatMoney(rule.amount)}',
                          style: TextStyle(
                            color: rule.isIncome ? incomeColor(context) : null,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Tekrarı durdur',
                          onPressed: () => _confirmStop(context, rule),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _confirmStop(BuildContext context, RecurringRule rule) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tekrar durdurulsun mu?'),
        content: Text(
          '${rule.category} artık her ay eklenmeyecek. '
          'Önceden eklenen kayıtlar silinmez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Durdur'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<ExpenseProvider>().deleteRecurring(rule.id);
    }
  }
}
