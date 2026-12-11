class Expense {
  final int? id;
  final String category;
  final double amount;
  final DateTime date;
  final int color; // Store color as ARGB integer
  /// Income entries are kept out of spending totals, charts and budgets.
  final bool isIncome;

  Expense({
    this.id,
    required this.category,
    required this.amount,
    required this.date,
    this.color = 0xFF000000, // Default black
    this.isIncome = false,
  });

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
    );
  }
}
