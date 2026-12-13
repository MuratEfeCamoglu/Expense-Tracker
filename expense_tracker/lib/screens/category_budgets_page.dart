import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import 'settings_page.dart';
import '../widgets/expense_item.dart';

/// Lists spending categories; tapping one sets or removes its monthly limit.
class CategoryBudgetsPage extends StatelessWidget {
  const CategoryBudgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final budgets = provider.categoryBudgets;
    final colors = provider.knownCategories();
    // Budgets can outlive the last expense of their category.
    final names = {...colors.keys, ...budgets.keys}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return Scaffold(
      appBar: AppBar(title: const Text('Kategori bütçeleri')),
      body: names.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Önce harcama ekleyin; kategorileri burada görürsünüz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).disabledColor),
                ),
              ),
            )
          : ListView(
              children: [
                for (final name in names)
                  ListTile(
                    leading: CategoryTile(
                      category: name,
                      color: colors[name] ?? 0xFF9E9E9E,
                      size: 36,
                    ),
                    title: Text(name),
                    subtitle: Text(
                      budgets[name] == null
                          ? 'Belirlenmedi'
                          : formatMoney(budgets[name]!),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final result = await showDialog<({double? value})>(
                        context: context,
                        builder: (_) => BudgetDialog(
                          title: '$name bütçesi',
                          initial: budgets[name],
                        ),
                      );
                      if (result != null) {
                        await provider.setCategoryBudget(name, result.value);
                      }
                    },
                  ),
              ],
            ),
    );
  }
}
