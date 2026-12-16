import 'package:flutter/services.dart';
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
import '../widgets/app_card.dart';
import '../widgets/receipt_view.dart';
import '../widgets/expense_item.dart';
import '../widgets/motion.dart';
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

/// Quick rise-and-fade route for the add page. The keyboard opens only once
/// it settles: opening both at once made every frame relayout the page.
Route<void> addEntryRoute(Widget page) => PageRouteBuilder(
  transitionDuration: const Duration(milliseconds: 280),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, animation, _, child) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

/// Category colours offered in the picker: the app's harmonised palette.
final _palette = [for (final c in categoryPalette) Color(c)];

class _AddExpensePageState extends State<AddExpensePage> {
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  late DateTime _selectedDate; // Late initialization
  Color _selectedColor = Color(categoryPalette[2]);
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

  final _amountFocus = FocusNode();

  /// Shows every category suggestion instead of the first row or two.
  bool _allCategories = false;

  @override
  void dispose() {
    _amountFocus.dispose();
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.expenseToEdit != null || _focusScheduled) return;
    _focusScheduled = true;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusAmount());
    } else {
      void listener(AnimationStatus status) {
        if (status != AnimationStatus.completed) return;
        animation.removeStatusListener(listener);
        _focusAmount();
      }

      animation.addStatusListener(listener);
    }
  }

  bool _focusScheduled = false;

  void _focusAmount() {
    if (mounted) _amountFocus.requestFocus();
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
      final provider = context.read<ExpenseProvider>();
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
        HapticFeedback.mediumImpact();
        Navigator.pop(context);
        messenger.showSnackBar(
          successSnackBar('$categoryText ${formatMoney(amount)} kaydedildi'),
        );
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
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.55);
    final editing = widget.expenseToEdit != null;
    final accent = _isIncome
        ? incomeColor(context)
        : theme.colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kapat',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        centerTitle: true,
        title: Text(
          '${_isIncome ? 'Gelir' : 'Harcama'} '
          '${editing ? 'Düzenle' : 'Ekle'}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: const StadiumBorder(),
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('Gider')),
              ButtonSegment(value: true, label: Text('Gelir')),
            ],
            selected: {_isIncome},
            onSelectionChanged: (v) => setState(() => _isIncome = v.single),
          ),
          const SizedBox(height: 28),

          // Amount: large, centred, borderless.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PopupMenuButton<String>(
                tooltip: 'Para birimi',
                initialValue: _currency,
                onSelected: _setCurrency,
                itemBuilder: (_) => [
                  for (final MapEntry(key: code, value: symbol)
                      in currencySymbols.entries)
                    PopupMenuItem(value: code, child: Text('$symbol  $code')),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    currencySymbols[_currency]!,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w500,
                      color: muted,
                    ),
                  ),
                ),
              ),
              IntrinsicWidth(
                child: TextField(
                  controller: _amountController,
                  focusNode: _amountFocus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    color: accent,
                    fontFeatures: tabularFigures,
                  ),
                  decoration: InputDecoration(
                    hintText: '0,00',
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          if (_currency != 'TRY') ...[
            const SizedBox(height: 16),
            TextField(
              controller: _rateController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: '1 ${currencySymbols[_currency]} = ? ₺',
                prefixIcon: const Icon(Icons.currency_exchange_rounded),
                helperText: switch (_amountInTry) {
                  final v? => 'Kaydedilecek: ${formatMoney(v)}',
                  null => 'Toplamlar ₺ üzerinden tutulur',
                },
              ),
            ),
          ],
          const SizedBox(height: 28),

          _Label('Kategori'),
          TextField(
            controller: _categoryController,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: _isIncome ? 'ör. Maaş' : 'ör. Market',
              prefixIcon: Padding(
                padding: const EdgeInsets.all(8),
                child: CategoryTile(
                  category: _categoryController.text,
                  color: _selectedColor.toARGB32(),
                  size: 32,
                ),
              ),
            ),
          ),
          _CategorySuggestions(
            income: _isIncome,
            selected: _categoryController.text.trim(),
            expanded: _allCategories,
            onToggle: () => setState(() => _allCategories = !_allCategories),
            onSelected: (name, color) => setState(() {
              HapticFeedback.selectionClick();
              _categoryController.text = name;
              _selectedColor = Color(color);
            }),
          ),
          const SizedBox(height: 24),

          _Label('Ayrıntılar'),
          DecoratedBox(
            decoration: cardDecoration(context),
            // Rows draw their ripples on this, inside the card's corners.
            child: Material(
              type: MaterialType.transparency,
              borderRadius: cardRadius,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.palette_outlined,
                    title: 'Renk',
                    onTap: _pickColor,
                    trailing: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _selectedColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 52),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    title: DateFormat('d MMMM y, EEEE').format(_selectedDate),
                    onTap: _pickDate,
                  ),
                  const Divider(height: 1, indent: 52),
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
                  if (!editing) ...[
                    const Divider(height: 1, indent: 52),
                    SwitchListTile(
                      secondary: const Icon(Icons.repeat_rounded),
                      title: const Text('Her ay tekrarla'),
                      subtitle: Text(
                        'Her ayın ${_selectedDate.day}. günü eklenir',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      value: _repeat,
                      onChanged: (v) => setState(() => _repeat = v),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      // Always reachable, riding above the keyboard.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _saveExpense,
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Kaydet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small muted heading above a form group.
class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: mutedColor(context),
      ),
    ),
  );
}

/// One tappable line of the details card.
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    shape: const RoundedRectangleBorder(borderRadius: cardRadius),
    leading: Icon(icon),
    title: Text(title),
    trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
  );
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(
        children: [
          if (hasPhoto)
            ReceiptThumbnail(name: stored, path: picked, size: 40)
          else
            const Icon(Icons.receipt_long_outlined),
          const SizedBox(width: 16),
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

/// Previously used categories, then common presets, as a grid of icon
/// tiles; tapping one fills in its name and color.
class _CategorySuggestions extends StatelessWidget {
  final void Function(String name, int color) onSelected;
  final bool income;
  final String selected;
  final bool expanded;
  final VoidCallback onToggle;

  /// Tiles shown before "Tümü": two rows of four.
  static const _collapsed = 8;

  const _CategorySuggestions({
    required this.onSelected,
    required this.income,
    required this.selected,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    // Read, not watch: the list need not follow live data while typing.
    final known = context.read<ExpenseProvider>().knownCategories(
      income: income,
    );
    final lower = {for (final k in known.keys) k.toLowerCase()};
    // Common categories and popular subscriptions follow the user's own.
    final all = {
      ...known,
      for (final (name, color)
          in income
              ? incomePresets
              : [...categoryPresets, ...subscriptionPresets])
        if (!lower.contains(name.toLowerCase())) name: color,
    }.entries.toList();
    if (all.isEmpty) return const SizedBox.shrink();
    final shown = expanded ? all : all.take(_collapsed).toList();
    final accent = Theme.of(context).colorScheme.secondary;
    final selectedKey = selected.toLowerCase();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.95,
            children: [
              for (final entry in shown)
                _CategoryChoice(
                  name: entry.key,
                  color: entry.value,
                  selected: entry.key.toLowerCase() == selectedKey,
                  accent: accent,
                  onTap: () => onSelected(entry.key, entry.value),
                ),
            ],
          ),
          if (all.length > _collapsed)
            TextButton(
              onPressed: onToggle,
              child: Text(expanded ? 'Daha az' : 'Tümü (${all.length})'),
            ),
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  final String name;
  final int color;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _CategoryChoice({
    required this.name,
    required this.color,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: Material(
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CategoryTile(category: name, color: color, size: 34),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
