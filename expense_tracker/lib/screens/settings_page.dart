import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/csv.dart';
import '../utils/format.dart';
import 'category_budgets_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _editBudget(BuildContext context) async {
    final provider = context.read<ExpenseProvider>();
    // null = cancelled; (value: null) = remove the budget.
    final result = await showDialog<({double? value})>(
      context: context,
      builder: (_) =>
          BudgetDialog(title: 'Aylık bütçe', initial: provider.monthlyBudget),
    );
    if (result != null) await provider.setMonthlyBudget(result.value);
  }

  Future<void> _pickReminder(BuildContext context) async {
    final provider = context.read<ExpenseProvider>();
    final time = await showTimePicker(
      context: context,
      initialTime:
          provider.reminderTime ?? const TimeOfDay(hour: 21, minute: 0),
      helpText: 'Hatırlatma saati',
    );
    if (time != null) await provider.setReminderTime(time);
  }

  Future<void> _exportCsv(BuildContext context) async {
    final expenses = context.read<ExpenseProvider>().expenses;
    final messenger = ScaffoldMessenger.of(context);
    if (expenses.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Dışa aktarılacak harcama yok')),
      );
      return;
    }
    // iPad anchors the share popover to the tapped tile.
    final box = context.findRenderObject() as RenderBox?;
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(expensesToCsv(expenses)),
              mimeType: 'text/csv',
            ),
          ],
          fileNameOverrides: ['harcamalar_$stamp.csv'],
          subject: 'Harcamalar ($stamp)',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Dışa aktarılamadı: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ExpenseProvider>(context);
    final isDark = provider.themeMode == ThemeMode.dark;
    final budget = provider.monthlyBudget;
    final reminder = provider.reminderTime;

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
          ListTile(
            leading: const Icon(Icons.pie_chart_outline),
            title: const Text('Kategori bütçeleri'),
            subtitle: Text(
              provider.categoryBudgets.isEmpty
                  ? 'Belirlenmedi'
                  : '${provider.categoryBudgets.length} kategori',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CategoryBudgetsPage()),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Bütçe uyarıları'),
            subtitle: const Text('Bütçenin %80\'i ve tamamı dolunca bildir'),
            value: provider.budgetAlertsEnabled,
            onChanged: provider.setBudgetAlertsEnabled,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.alarm),
            title: const Text('Günlük hatırlatma'),
            subtitle: Text(
              reminder == null
                  ? 'Kapalı'
                  : 'Her gün ${reminder.format(context)}',
            ),
            value: reminder != null,
            onChanged: (on) =>
                on ? _pickReminder(context) : provider.setReminderTime(null),
          ),
          if (reminder != null)
            ListTile(
              contentPadding: const EdgeInsets.only(left: 72, right: 16),
              title: const Text('Saati değiştir'),
              onTap: () => _pickReminder(context),
            ),
          Builder(
            builder: (tileContext) => ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Dışa aktar (CSV)'),
              subtitle: Text('${provider.expenses.length} kayıt'),
              onTap: () => _exportCsv(tileContext),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pops null when cancelled, (value: null) to remove, (value: x) to save.
class BudgetDialog extends StatefulWidget {
  final String title;
  final double? initial;

  const BudgetDialog({super.key, required this.title, this.initial});

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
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
      title: Text(widget.title),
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
