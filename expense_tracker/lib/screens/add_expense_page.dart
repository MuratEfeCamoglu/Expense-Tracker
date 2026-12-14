import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../services/receipt_scanner.dart';
import '../services/receipts.dart';
import '../utils/format.dart';
import '../widgets/receipt_view.dart';
import '../widgets/expense_item.dart';
import '../utils/category_icons.dart';

class AddExpensePage extends StatefulWidget {
  final Expense? expenseToEdit;
  final DateTime? initialDate;
  final bool initialIsIncome;

  const AddExpensePage({
    super.key,
    this.expenseToEdit,
    this.initialDate,
    this.initialIsIncome = false,
  });

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

/// Light, base and dark shade of every Material hue, plus neutrals.
final _palette = [
  for (final c in Colors.primaries) ...[c.shade300, c, c.shade800],
  Colors.grey,
  Colors.grey.shade800,
  Colors.black,
];

class _AddExpensePageState extends State<AddExpensePage> {
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  late DateTime _selectedDate; // Late initialization
  Color _selectedColor = Colors.blue;
  final _rateController = TextEditingController();
  bool _isIncome = false;
  bool _repeat = false;
  String _currency = 'TRY';

  /// Stored receipt of the edited entry, kept unless removed or replaced.
  String? _receipt;

  /// Newly picked photo, copied into the receipts folder on save.
  String? _pickedReceipt;

  /// True while the picked photo is read for its total.
  bool _scanning = false;

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Prioritize edit date -> passed initial date -> current date
    _selectedDate =
        widget.expenseToEdit?.date ?? widget.initialDate ?? DateTime.now();
    _isIncome = widget.initialIsIncome;
    if (widget.expenseToEdit != null) {
      _amountController.text = widget.expenseToEdit!.amount
          .toStringAsFixed(2)
          .replaceAll('.', ',');
      _categoryController.text = widget.expenseToEdit!.category;
      _selectedDate = widget.expenseToEdit!.date;
      _selectedColor = Color(widget.expenseToEdit!.color);
      _isIncome = widget.expenseToEdit!.isIncome;
      _receipt = widget.expenseToEdit!.receipt;
      final edited = widget.expenseToEdit!;
      if (edited.isForeign) {
        _currency = edited.currency;
        _amountController.text = _decimal(edited.originalAmount!);
        _rateController.text = _decimal(
          edited.amount / edited.originalAmount!,
          digits: 4,
        );
      }
    }
  }

  static String _decimal(double v, {int digits = 2}) {
    var text = v.toStringAsFixed(digits);
    if (digits > 2) text = text.replaceFirst(RegExp(r'0{1,2}$'), '');
    return text.replaceAll('.', ',');
  }

  void _setCurrency(String currency) {
    setState(() {
      _currency = currency;
      if (currency != 'TRY' && _rateController.text.isEmpty) {
        final rate = context.read<ExpenseProvider>().rateFor(currency);
        if (rate != null) _rateController.text = _decimal(rate, digits: 4);
      }
    });
  }

  /// The entered amount in ₺, or null while amount or rate is missing.
  double? get _amountInTry {
    final amount = parseAmount(_amountController.text);
    if (amount == null) return null;
    if (_currency == 'TRY') return amount;
    final rate = parseAmount(_rateController.text);
    return rate == null ? null : amount * rate;
  }

  Future<void> _pickReceipt(ImageSource source) async {
    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (photo == null) return;
      setState(() {
        _pickedReceipt = photo.path;
        _scanning = true;
      });
      final total = await scanReceiptTotal(photo.path);
      if (!mounted) return;
      setState(() => _scanning = false);
      if (total == null) return;
      void apply() => setState(() {
        _currency = 'TRY';
        _amountController.text = _decimal(total);
      });
      // Never overwrite an amount the user already typed without asking.
      final empty = _amountController.text.trim().isEmpty;
      if (empty) apply();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fişteki tutar: ${formatMoney(total)}'),
          action: empty
              ? null
              : SnackBarAction(label: 'Kullan', onPressed: apply),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _scanning = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Fotoğraf alınamadı: $e')));
      }
    }
  }

  Future<void> _saveExpense() async {
    final amountText = _amountController.text;
    final categoryText = _categoryController.text.trim();

    if (amountText.isEmpty || categoryText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tutar ve kategori girin')),
      );
      return;
    }

    final original = parseAmount(amountText);
    if (original == null || original <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen geçerli, sıfırdan büyük bir tutar girin'),
        ),
      );
      return;
    }
    final foreign = _currency != 'TRY';
    final rate = foreign ? parseAmount(_rateController.text) : 1.0;
    if (rate == null || rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lütfen 1 ${currencySymbols[_currency]} için ₺ kuru girin',
          ),
        ),
      );
      return;
    }
    // Rounded to kuruş so totals match what the list shows.
    final amount = (original * rate * 100).roundToDouble() / 100;

    try {
      final provider = Provider.of<ExpenseProvider>(context, listen: false);
      if (foreign) await provider.setRate(_currency, rate);
      final receipt = _pickedReceipt != null
          ? await Receipts.save(_pickedReceipt!)
          : _receipt;

      if (widget.expenseToEdit != null) {
        final updatedExpense = Expense(
          id: widget.expenseToEdit!.id,
          category: categoryText,
          amount: amount,
          date: _selectedDate,
          color: _selectedColor.toARGB32(),
          isIncome: _isIncome,
          currency: _currency,
          originalAmount: foreign ? original : null,
          receipt: receipt,
        );
        await provider.updateExpense(updatedExpense);
      } else {
        final newExpense = Expense(
          category: categoryText,
          amount: amount,
          date: _selectedDate,
          color: _selectedColor.toARGB32(),
          isIncome: _isIncome,
          currency: _currency,
          originalAmount: foreign ? original : null,
          receipt: receipt,
        );
        if (_repeat) {
          await provider.addRecurring(newExpense);
        } else {
          await provider.addExpense(newExpense);
        }
      }

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Kaydedilemedi: $e')));
      }
    }
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100), // Allow future dates
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  void _pickColor() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Renk seçin'),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: _selectedColor,
            availableColors: _palette,
            onColorChanged: (color) {
              setState(() => _selectedColor = color);
              Navigator.of(context).pop();
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '${_isIncome ? 'Gelir' : 'Harcama'} '
          '${widget.expenseToEdit != null ? 'Düzenle' : 'Ekle'}',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              80,
            ), // Extra bottom padding
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Gider'),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Gelir'),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {_isIncome},
                    onSelectionChanged: (v) =>
                        setState(() => _isIncome = v.single),
                  ),
                ),
                const SizedBox(height: 20),

                // Amount
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autofocus: widget.expenseToEdit == null,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '0,00',
                    prefixIcon: PopupMenuButton<String>(
                      tooltip: 'Para birimi',
                      initialValue: _currency,
                      onSelected: _setCurrency,
                      itemBuilder: (_) => [
                        for (final MapEntry(key: code, value: symbol)
                            in currencySymbols.entries)
                          PopupMenuItem(
                            value: code,
                            child: Text('$symbol  $code'),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              currencySymbols[_currency]!,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down, size: 20),
                          ],
                        ),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                ),
                if (_currency != 'TRY') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _rateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: '1 ${currencySymbols[_currency]} = ? ₺',
                      prefixIcon: const Icon(Icons.currency_exchange),
                      helperText: switch (_amountInTry) {
                        final v? => 'Kaydedilecek: ${formatMoney(v)}',
                        null => 'Toplamlar ₺ üzerinden tutulur',
                      },
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Custom Category Name
                TextField(
                  controller: _categoryController,
                  decoration: InputDecoration(
                    hintText: _isIncome
                        ? 'Kategori (ör. Maaş)'
                        : 'Kategori (ör. Market)',
                    prefixIcon: const Icon(Icons.category),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                ),
                _CategorySuggestions(
                  income: _isIncome,
                  onSelected: (name, color) => setState(() {
                    _categoryController.text = name;
                    _selectedColor = Color(color);
                  }),
                ),
                const SizedBox(height: 20),

                // Color Picker Row
                GestureDetector(
                  onTap: _pickColor,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Text('Kategori rengi'),
                        const Spacer(),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _selectedColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Date
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 10),
                        Text(
                          DateFormat('d MMMM y, EEEE').format(_selectedDate),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _ReceiptField(
                  stored: _receipt,
                  picked: _pickedReceipt,
                  scanning: _scanning,
                  onPick: _pickReceipt,
                  onRemove: () => setState(() {
                    _receipt = null;
                    _pickedReceipt = null;
                  }),
                ),
                if (widget.expenseToEdit == null) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    secondary: const Icon(Icons.repeat),
                    title: const Text('Her ay tekrarla'),
                    subtitle: Text(
                      'Her ayın ${_selectedDate.day}. günü otomatik eklenir',
                    ),
                    value: _repeat,
                    onChanged: (v) => setState(() => _repeat = v),
                  ),
                ],
                const SizedBox(height: 40),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saveExpense,
                    child: const Text(
                      'Kaydet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Attach, view or remove a receipt photo.
class _ReceiptField extends StatelessWidget {
  final String? stored;
  final String? picked;
  final bool scanning;
  final void Function(ImageSource) onPick;
  final VoidCallback onRemove;

  const _ReceiptField({
    required this.stored,
    required this.picked,
    required this.scanning,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = stored != null || picked != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (hasPhoto)
            ReceiptThumbnail(name: stored, path: picked, size: 56)
          else
            const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.receipt_long),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              scanning
                  ? 'Fiş okunuyor…'
                  : hasPhoto
                  ? 'Fiş eklendi'
                  : 'Fiş fotoğrafı',
            ),
          ),
          IconButton(
            tooltip: 'Fotoğraf çek',
            icon: const Icon(Icons.photo_camera_outlined),
            onPressed: () => onPick(ImageSource.camera),
          ),
          IconButton(
            tooltip: 'Galeriden seç',
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: () => onPick(ImageSource.gallery),
          ),
          if (hasPhoto)
            IconButton(
              tooltip: 'Fişi kaldır',
              icon: const Icon(Icons.delete_outline),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

/// Previously used categories; tapping one fills in its name and color.
class _CategorySuggestions extends StatelessWidget {
  final void Function(String name, int color) onSelected;
  final bool income;

  const _CategorySuggestions({required this.onSelected, required this.income});

  @override
  Widget build(BuildContext context) {
    final known = context.watch<ExpenseProvider>().knownCategories(
      income: income,
    );
    final lower = {for (final k in known.keys) k.toLowerCase()};
    // Common categories and popular subscriptions follow the user's own.
    final categories = {
      ...known,
      for (final (name, color)
          in income
              ? incomePresets
              : [...categoryPresets, ...subscriptionPresets])
        if (!lower.contains(name.toLowerCase())) name: color,
    };
    if (categories.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final entry in categories.entries)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  avatar: CategoryTile(
                    category: entry.key,
                    color: entry.value,
                    size: 22,
                  ),
                  label: Text(entry.key),
                  onPressed: () => onSelected(entry.key, entry.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
