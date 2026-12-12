import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../services/app_lock.dart';
import '../utils/backup.dart';
import '../utils/csv.dart';
import '../utils/format.dart';
import 'category_budgets_page.dart';
import 'recurring_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _setAppLock(
    BuildContext context,
    Authenticator auth,
    bool on,
  ) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (on && !await auth.isAvailable()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Önce cihazda ekran kilidi veya parmak izi ayarlayın'),
        ),
      );
      return;
    }
    // Confirm both ways, so someone else can't switch it off.
    if (!await auth.authenticate()) return;
    await provider.setAppLockEnabled(on);
  }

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
    if (expenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dışa aktarılacak harcama yok')),
      );
      return;
    }
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _shareFile(
      context,
      text: expensesToCsv(expenses),
      mimeType: 'text/csv',
      fileName: 'harcamalar_$stamp.csv',
      subject: 'Harcamalar ($stamp)',
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _shareFile(
      context,
      text: backupToJson(context.read<ExpenseProvider>().backup),
      mimeType: 'application/json',
      fileName: 'harcama_yedek_$stamp.json',
      subject: 'Harcama Takibi yedeği ($stamp)',
    );
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final Backup backup;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Yedek dosyasını seçin',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      backup = parseBackup(utf8.decode(await file.readAsBytes()));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is FormatException ? e.message : 'Dosya okunamadı: $e',
          ),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yedekten geri yükle'),
        content: Text(
          'Yedekteki ${backup.expenses.length} kayıt ve bütçe ayarları '
          'yüklenecek. Şu anki ${provider.expenses.length} kayıt silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Geri yükle'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await provider.restoreBackup(backup);
      messenger.showSnackBar(
        SnackBar(
          content: Text('${backup.expenses.length} kayıt geri yüklendi'),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Geri yüklenemedi: $e')));
    }
  }

  Future<void> _shareFile(
    BuildContext context, {
    required String text,
    required String mimeType,
    required String fileName,
    required String subject,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    // iPad anchors the share popover to the tapped tile.
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(text), mimeType: mimeType)],
          fileNameOverrides: [fileName],
          subject: subject,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Paylaşılamadı: $e')));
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
          ListTile(
            leading: const Icon(Icons.repeat),
            title: const Text('Tekrarlayan kayıtlar'),
            subtitle: Text(
              provider.recurringRules.isEmpty
                  ? 'Yok'
                  : '${provider.recurringRules.length} kayıt',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RecurringPage()),
            ),
          ),
          if (context.read<Authenticator?>() case final auth?)
            SwitchListTile(
              secondary: const Icon(Icons.lock_outline),
              title: const Text('Uygulama kilidi'),
              subtitle: const Text(
                'Açılışta parmak izi, yüz veya ekran kilidi',
              ),
              value: provider.appLockEnabled,
              onChanged: (on) => _setAppLock(context, auth, on),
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
          Builder(
            builder: (tileContext) => ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: const Text('Yedekle'),
              subtitle: const Text('Kayıtlar ve bütçeler, JSON dosyası'),
              onTap: () => _exportBackup(tileContext),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings_backup_restore),
            title: const Text('Yedekten geri yükle'),
            subtitle: const Text('Mevcut kayıtların yerine geçer'),
            onTap: () => _restoreBackup(context),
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
