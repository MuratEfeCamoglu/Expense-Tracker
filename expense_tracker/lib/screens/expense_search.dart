import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';
import '../widgets/expense_item.dart';

class ExpenseSearchDelegate extends SearchDelegate<void> {
  ExpenseSearchDelegate()
    : super(
        searchFieldLabel: 'Kategori veya tutar ara',
        keyboardType: TextInputType.text,
      );

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
      ),
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        icon: const Icon(Icons.clear),
        tooltip: 'Temizle',
        onPressed: () => query = '',
      ),
  ];

  @override
  Widget buildLeading(BuildContext context) => const BackButton();

  @override
  Widget buildResults(BuildContext context) => _results(context);

  // Results update as the user types; the data set is small and local.
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final expenses = context.watch<ExpenseProvider>().expenses;
    final hint = Theme.of(context).disabledColor;

    if (query.trim().isEmpty) {
      return Center(
        child: Text(
          'Tüm aylarda kategori adına veya tutara göre arayın',
          style: TextStyle(color: hint),
          textAlign: TextAlign.center,
        ),
      );
    }

    final results = searchExpenses(expenses, query);
    if (results.isEmpty) {
      return Center(
        child: Text(
          '"${query.trim()}" için sonuç yok',
          style: TextStyle(color: hint),
        ),
      );
    }

    var spent = 0.0, income = 0.0;
    for (final e in results) {
      e.isIncome ? income += e.amount : spent += e.amount;
    }
    final summary = spent > 0 && income > 0
        ? 'Net ${formatMoney(income - spent)}'
        : 'Toplam ${formatMoney(spent + income)}';
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: results.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(25, 16, 25, 4),
            child: Row(
              children: [
                Text('${results.length} sonuç'),
                const Spacer(),
                Text(
                  summary,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }
        final expense = results[index - 1];
        return ExpenseItem(
          key: ValueKey(expense.id),
          expense: expense,
          onDelete: (context) => deleteWithUndo(context, expense),
          onEdit: (context) => openEditPage(context, expense),
        );
      },
    );
  }
}
