import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../utils/format.dart';
import '../utils/planning.dart';
import 'app_card.dart';

final _compact = NumberFormat.compact(locale: 'tr_TR');

/// Month grid of what was spent each day, with each week's total in the
/// last column. Busier days get a stronger tint; tapping a day or a week
/// shows its exact amount below the grid.
class SpendingCalendar extends StatefulWidget {
  final DateTime month;

  /// Expense total per day of [month]; index 0 is the 1st.
  final List<double> days;

  const SpendingCalendar({super.key, required this.month, required this.days});

  @override
  State<SpendingCalendar> createState() => _SpendingCalendarState();
}

class _SpendingCalendarState extends State<SpendingCalendar> {
  /// Selected day (1-based) or, when negative, week row -(index + 1).
  int? _selected;

  static const _weekdays = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final muted = mutedColor(context);
    final days = widget.days;
    final weeks = weeklySpending(days, widget.month);
    final offset = firstWeekdayOffset(widget.month);
    final peak = days.fold<double>(0, (m, v) => v > m ? v : m);
    final now = DateTime.now();
    final today =
        now.year == widget.month.year && now.month == widget.month.month
        ? now.day
        : null;

    Widget header(String text) => Center(
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
    );

    Widget cell({
      required String top,
      required double amount,
      required bool selected,
      required VoidCallback onTap,
      Color? fill,
      bool bold = false,
      bool outlined = false,
    }) => Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: selected ? accent.withValues(alpha: 0.28) : fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: outlined
              ? BorderSide(color: accent, width: 1.2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  top,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amount > 0 ? _compact.format(amount) : '·',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                      color: amount > 0 ? null : muted,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    void select(int key) =>
        setState(() => _selected = _selected == key ? null : key);

    final rows = <TableRow>[
      TableRow(
        children: [for (final d in _weekdays) header(d), header('Hafta')],
      ),
      for (var w = 0; w < weeks.length; w++)
        TableRow(
          children: [
            for (var c = 0; c < 7; c++)
              () {
                final day = w * 7 + c - offset + 1;
                if (day < 1 || day > days.length) return const SizedBox();
                final amount = days[day - 1];
                return cell(
                  top: '$day',
                  amount: amount,
                  selected: _selected == day,
                  outlined: day == today,
                  fill: amount > 0 && peak > 0
                      ? accent.withValues(alpha: 0.06 + 0.22 * amount / peak)
                      : null,
                  onTap: () => select(day),
                );
              }(),
            cell(
              top: '${w + 1}.',
              amount: weeks[w],
              bold: true,
              selected: _selected == -(w + 1),
              fill: theme.colorScheme.onSurface.withValues(alpha: 0.05),
              onTap: () => select(-(w + 1)),
            ),
          ],
        ),
    ];

    final total = days.fold<double>(0, (s, v) => s + v);
    final sel = _selected;
    final String detail;
    if (sel == null) {
      final spentDays = days.where((v) => v > 0).length;
      detail = spentDays == 0
          ? 'Bu ay henüz harcama yok'
          : 'Toplam ${formatMoney(total)} · $spentDays günde harcama';
    } else if (sel > 0) {
      final date = DateTime(widget.month.year, widget.month.month, sel);
      detail =
          '${DateFormat('d MMMM, EEEE').format(date)}: '
          '${formatMoney(days[sel - 1])}';
    } else {
      final w = -sel - 1;
      final first = (w * 7 - offset + 1).clamp(1, days.length);
      final last = (w * 7 - offset + 7).clamp(1, days.length);
      detail =
          '$first–$last ${DateFormat('MMMM').format(widget.month)}: '
          '${formatMoney(weeks[w])}';
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
      child: Column(
        children: [
          Table(
            columnWidths: const {7: FlexColumnWidth(1.25)},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: rows,
          ),
          const SizedBox(height: 10),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: sel == null ? muted : null),
          ),
        ],
      ),
    );
  }
}
