import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';

class AddExpensePage extends StatefulWidget {
  final Expense? expenseToEdit;
  final DateTime? initialDate;

  const AddExpensePage({super.key, this.expenseToEdit, this.initialDate});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  late DateTime _selectedDate; // Late initialization
  Color _selectedColor = Colors.blue;

  @override
  void initState() {
    super.initState();
    // Prioritize edit date -> passed initial date -> current date
    _selectedDate =
        widget.expenseToEdit?.date ?? widget.initialDate ?? DateTime.now();
    if (widget.expenseToEdit != null) {
      _amountController.text = widget.expenseToEdit!.amount
          .toStringAsFixed(2)
          .replaceAll('.', ',');
      _categoryController.text = widget.expenseToEdit!.category;
      _selectedDate = widget.expenseToEdit!.date;
      _selectedColor = Color(widget.expenseToEdit!.color);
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

    final amount = parseAmount(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen geçerli, sıfırdan büyük bir tutar girin'),
        ),
      );
      return;
    }

    try {
      final provider = Provider.of<ExpenseProvider>(context, listen: false);

      if (widget.expenseToEdit != null) {
        final updatedExpense = Expense(
          id: widget.expenseToEdit!.id,
          category: categoryText,
          amount: amount,
          date: _selectedDate,
          color: _selectedColor.toARGB32(),
        );
        await provider.updateExpense(updatedExpense);
      } else {
        final newExpense = Expense(
          category: categoryText,
          amount: amount,
          date: _selectedDate,
          color: _selectedColor.toARGB32(),
        );
        await provider.addExpense(newExpense);
      }

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Harcama kaydedildi')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Harcama kaydedilemedi: $e')));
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
          widget.expenseToEdit != null ? 'Harcamayı Düzenle' : 'Harcama Ekle',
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
                // Amount
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autofocus: widget.expenseToEdit == null,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '0,00',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '₺',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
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
                const SizedBox(height: 20),

                // Custom Category Name
                TextField(
                  controller: _categoryController,
                  decoration: InputDecoration(
                    hintText: 'Kategori (ör. Market)',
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

/// Previously used categories; tapping one fills in its name and color.
class _CategorySuggestions extends StatelessWidget {
  final void Function(String name, int color) onSelected;

  const _CategorySuggestions({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<ExpenseProvider>().knownCategories;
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
                  avatar: CircleAvatar(
                    backgroundColor: Color(entry.value),
                    radius: 6,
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
