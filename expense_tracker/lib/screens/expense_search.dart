import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/filter.dart';
import '../utils/format.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/expense_item.dart';

class ExpenseSearchDelegate extends SearchDelegate<void> {
  /// SearchDelegate has no setState; results listen to this instead.
  final _filter = ValueNotifier(const ExpenseFilter());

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
    ValueListenableBuilder(
      valueListenable: _filter,
      builder: (context, filter, _) => IconButton(
        tooltip: 'Filtrele',
        icon: Badge(
          isLabelVisible: !filter.isEmpty,
          label: Text('${filter.activeCount}'),
          child: const Icon(Icons.tune),
        ),
        onPressed: () => _openFilters(context),
      ),
    ),
  ];

  Future<void> _openFilters(BuildContext context) async {
    final provider = context.read<ExpenseProvider>();
    final categories = {
      ...provider.knownCategories().keys,
      ...provider.knownCategories(income: true).keys,
    }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final result = await showModalBottomSheet<ExpenseFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          FilterSheet(initial: _filter.value, categories: categories),
    );
    if (result != null) _filter.value = result;
  }

  @override
  Widget buildLeading(BuildContext context) => const BackButton();

  @override
  Widget buildResults(BuildContext context) => _results(context);

  // Results update as the user types; the data set is small and local.
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) => ValueListenableBuilder(
    valueListenable: _filter,
    builder: (context, filter, _) => _list(context, filter),
  );

  Widget _list(BuildContext context, ExpenseFilter filter) {
    final expenses = context.watch<ExpenseProvider>().expenses;
    final hint = Theme.of(context).disabledColor;
    final hasQuery = query.trim().isNotEmpty;

    if (!hasQuery && filter.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Tüm aylarda kategori adına veya tutara göre arayın '
            'ya da filtre seçin',
            style: TextStyle(color: hint),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final results = filterExpenses(
      hasQuery ? searchExpenses(expenses, query) : expenses,
      filter,
    );
    if (results.isEmpty) {
      return Center(
        child: Text(
          hasQuery
              ? '"${query.trim()}" için sonuç yok'
              : 'Filtreye uyan kayıt yok',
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
