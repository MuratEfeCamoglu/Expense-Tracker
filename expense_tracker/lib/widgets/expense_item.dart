import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../screens/add_expense_page.dart';
import '../utils/format.dart';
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
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(
                                expense.color == 0 ? 0xFF000000 : expense.color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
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
          onPressed: () => provider.addExpense(expense),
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
