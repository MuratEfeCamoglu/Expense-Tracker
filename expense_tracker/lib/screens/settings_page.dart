import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _editBudget(BuildContext context) async {
    final provider = context.read<ExpenseProvider>();
    // null = cancelled; (value: null) = remove the budget.
    final result = await showDialog<({double? value})>(
      context: context,
      builder: (_) => _BudgetDialog(initial: provider.monthlyBudget),
    );
    if (result != null) await provider.setMonthlyBudget(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ExpenseProvider>(context);
    final isDark = provider.themeMode == ThemeMode.dark;
    final budget = provider.monthlyBudget;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Koyu tema'),
            subtitle: const Text('Uygulamayı koyu renklerle göster'),
            value: isDark,
            onChanged: (value) {
              provider.toggleTheme(value);
            },
            secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
          ),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Aylık bütçe'),
            subtitle: Text(
              budget == null ? 'Belirlenmedi' : formatMoney(budget),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editBudget(context),
          ),
        ],
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  final double? initial;

  const _BudgetDialog({this.initial});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _controller = TextEditingController(
    text: widget.initial?.toStringAsFixed(2).replaceAll('.', ','),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = parseAmount(_controller.text);
    if (value == null || value <= 0) {
      setState(() => _error = 'Sıfırdan büyük bir tutar girin');
      return;
    }
    Navigator.pop(context, (value: value));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Aylık bütçe'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          prefixText: '₺ ',
          hintText: '0,00',
          errorText: _error,
        ),
      ),
      actions: [
        if (widget.initial != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (value: null)),
            child: const Text('Kaldır'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        TextButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}
