import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../screens/add_expense_page.dart';
import '../utils/category_icons.dart';
import '../utils/format.dart';
import 'motion.dart';
import 'receipt_view.dart';

class ExpenseItem extends StatelessWidget {
  final Expense expense;
  final Function(BuildContext)? onDelete;
  final Function(BuildContext)? onEdit;

  const ExpenseItem({
    super.key,
    required this.expense,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDarkMode ? Colors.white : Colors.black;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 10),
      child: Slidable(
        endActionPane: ActionPane(
          motion: const StretchMotion(),
          children: [
            SlidableAction(
              onPressed: onEdit,
              icon: Icons.edit,
              label: 'Düzenle',
              backgroundColor: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(12),
            ),
            SlidableAction(
              onPressed: onDelete,
              icon: Icons.delete,
              label: 'Sil',
              backgroundColor: Colors.red.shade400,
              borderRadius: BorderRadius.circular(12),
            ),
          ],
        ),
        child: Pressable(
          child: GestureDetector(
            onTap: onEdit == null ? null : () => onEdit!(context),
            child: Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  if (!isDarkMode)
                    BoxShadow(
                      color: Colors.grey.withAlpha(26),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CategoryAvatar(expense: expense),
                  const SizedBox(width: 14),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                expense.category,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          DateFormat('d MMMM y, EEEE').format(expense.date),
                          style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Price
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        expense.isIncome
                            ? '+${formatMoney(expense.amount)}'
                            : formatMoney(expense.amount),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: expense.isIncome
                              ? incomeColor(context)
                              : textColor,
                        ),
                      ),
                      if (expense.isForeign)
                        Text(
                          formatCurrency(
                            expense.originalAmount!,
                            expense.currency,
                          ),
                          style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  if (expense.receipt case final receipt?) ...[
                    const SizedBox(width: 12),
                    ReceiptThumbnail(name: receipt, size: 40),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [CategoryTile] of an entry; income entries get a small arrow badge.
class CategoryAvatar extends StatelessWidget {
  final Expense expense;
  final double size;

  const CategoryAvatar({super.key, required this.expense, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CategoryTile(
            category: expense.category,
            color: expense.color,
            size: size,
          ),
          if (expense.isIncome)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.south_west_rounded,
                  size: 14,
                  color: incomeColor(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rounded tile tinted with the category colour, showing the category's
/// icon (in the brand colour for known services) or else its initial.
class CategoryTile extends StatelessWidget {
  final String category;
  final int color;
  final double size;

  const CategoryTile({
    super.key,
    required this.category,
    required this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.primary;
    final style = categoryStyle(category);
    final value = style?.brandColor ?? color;
    // Black (the default) would vanish on dark cards.
    final tint = value == 0 || value == 0xFF000000 ? ink : Color(value);
    final Widget glyph;
    if (style != null) {
      glyph = Icon(style.icon, size: size * 0.5, color: tint);
    } else {
      final name = category.trim();
      final initial = name.isEmpty ? '?' : name.characters.first;
      glyph = Text(
        // Dart's toUpperCase is not Turkish-aware for the dotted i.
        upperTr(initial),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
          color: tint,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint.withValues(alpha: 0.28), tint.withValues(alpha: 0.12)],
        ),
      ),
      child: ExcludeSemantics(child: glyph),
    );
  }
}

/// Green that stays readable on both light and dark cards.
Color incomeColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.green.shade300
    : Colors.green.shade700;

/// Deletes [expense] and offers to restore it from a snackbar.
Future<void> deleteWithUndo(BuildContext context, Expense expense) async {
  final provider = context.read<ExpenseProvider>();
  final messenger = ScaffoldMessenger.of(context);
  await provider.deleteExpense(expense.id!);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('"${expense.category}" silindi'),
        action: SnackBarAction(
          label: 'Geri al',
          // Re-inserts with the same id.
          onPressed: () => provider.restoreExpense(expense),
        ),
      ),
    );
}

void openEditPage(BuildContext context, Expense expense) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => AddExpensePage(expenseToEdit: expense),
    ),
  );
}
