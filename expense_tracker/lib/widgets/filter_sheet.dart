import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../utils/filter.dart';
import '../utils/format.dart';

/// Bottom sheet that edits an [ExpenseFilter]; pops the new filter.
class FilterSheet extends StatefulWidget {
  final ExpenseFilter initial;
  final List<String> categories;

  const FilterSheet({
    super.key,
    required this.initial,
    required this.categories,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late DateTime? _from = widget.initial.from;
  late DateTime? _to = widget.initial.to;
  String? _amountError;
  late final Set<String> _categories = {...widget.initial.categories};
  late final _min = TextEditingController(
    text: _amountText(widget.initial.minAmount),
  );
  late final _max = TextEditingController(
    text: _amountText(widget.initial.maxAmount),
  );

  // No thousands separator: parseAmount reads "1.500" as 1,5.
  static String _amountText(double? v) => v == null
      ? ''
      : v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toString().replaceAll('.', ',');

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : null,
      helpText: 'Tarih aralığı',
      saveText: 'Seç',
    );
    if (range != null) {
      setState(() {
        _from = range.start;
        _to = range.end;
      });
    }
  }

  void _apply() {
    final min = parseAmount(_min.text);
    final max = parseAmount(_max.text);
    if (min != null && max != null && min > max) {
      // A snackbar would sit behind the sheet.
      setState(() => _amountError = 'En az tutar en çoktan büyük olamaz');
      return;
    }
    Navigator.pop(
      context,
      ExpenseFilter(
        from: _from,
        to: _to,
        categories: _categories,
        minAmount: min,
        maxAmount: max,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM y');
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Filtreler', style: textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('Tarih', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _from == null
                          ? 'Tüm tarihler'
                          : '${dateFormat.format(_from!)} – '
                                '${dateFormat.format(_to!)}',
                    ),
                    onPressed: _pickRange,
                  ),
                ),
                if (_from != null)
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Tarihi temizle',
                    onPressed: () => setState(() => _from = _to = null),
                  ),
              ],
            ),
            if (widget.categories.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Kategori', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in widget.categories)
                    FilterChip(
                      label: Text(c),
                      selected: _categories.contains(c),
                      onSelected: (on) => setState(
                        () => on ? _categories.add(c) : _categories.remove(c),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text('Tutar', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _min,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'En az',
                      prefixText: '₺',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _max,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'En çok',
                      prefixText: '₺',
                      errorText: _amountError,
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() => _amountError = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, const ExpenseFilter()),
                  child: const Text('Sıfırla'),
                ),
                const Spacer(),
                FilledButton(onPressed: _apply, child: const Text('Uygula')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
