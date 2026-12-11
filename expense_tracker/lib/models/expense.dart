class Expense {
  final int? id;
  final String category;

  /// Always in ₺; totals, charts and budgets use this.
  final double amount;
  final DateTime date;
  final int color; // Store color as ARGB integer
  /// Income entries are kept out of spending totals, charts and budgets.
  final bool isIncome;

  /// Currency the entry was paid in ('TRY', 'USD', 'EUR').
  final String currency;

  /// What was paid in [currency], for entries not paid in ₺.
  final double? originalAmount;

  /// File name of the receipt photo inside the app's receipts folder.
  final String? receipt;

  Expense({
    this.id,
    required this.category,
    required this.amount,
    required this.date,
    this.color = 0xFF000000, // Default black
    this.isIncome = false,
    this.currency = 'TRY',
    this.originalAmount,
    this.receipt,
  });

  bool get isForeign => currency != 'TRY' && originalAmount != null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'amount': amount,
      'date': date.toIso8601String(),
      'color': color,
      'month': date.month,
      'year': date.year,
      'is_income': isIncome ? 1 : 0,
      'currency': currency,
      'original_amount': originalAmount,
      'receipt': receipt,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      category: map['category'],
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date']),
      color: map['color'] ?? 0xFF000000,
      isIncome: map['is_income'] == 1,
      currency: map['currency'] as String? ?? 'TRY',
      originalAmount: (map['original_amount'] as num?)?.toDouble(),
      receipt: map['receipt'] as String?,
    );
  }
}
