/// Money put into (or, when negative, taken out of) a savings goal.
class SavingsDeposit {
  final double amount;
  final DateTime date;

  const SavingsDeposit(this.amount, this.date);

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'date': date.toIso8601String(),
  };

  factory SavingsDeposit.fromJson(Map<String, dynamic> json) => SavingsDeposit(
    (json['amount'] as num).toDouble(),
    DateTime.parse(json['date'] as String),
  );
}

/// Something the user is saving for. Deposits are kept apart from
/// entries: they do not change spending or income totals.
class SavingsGoal {
  final String id;
  final String name;
  final double target;
  final int color;

  /// Date the target should be reached by; null when open-ended.
  final DateTime? deadline;

  /// Oldest first.
  final List<SavingsDeposit> deposits;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.target,
    required this.color,
    this.deadline,
    this.deposits = const [],
  });

  double get saved => deposits.fold(0, (sum, d) => sum + d.amount);

  /// 0-1.
  double get progress => target <= 0 ? 0 : (saved / target).clamp(0, 1);

  bool get reached => saved >= target;

  /// What has to be saved each month, this one included, to reach the
  /// target by the deadline. Null without a deadline or once reached.
  double? monthlyNeeded(DateTime now) {
    if (deadline == null || reached) return null;
    final months =
        (deadline!.year - now.year) * 12 + deadline!.month - now.month + 1;
    return (target - saved) / (months < 1 ? 1 : months);
  }

  SavingsGoal copyWith({
    String? name,
    double? target,
    int? color,
    DateTime? Function()? deadline,
    List<SavingsDeposit>? deposits,
  }) => SavingsGoal(
    id: id,
    name: name ?? this.name,
    target: target ?? this.target,
    color: color ?? this.color,
    deadline: deadline == null ? this.deadline : deadline(),
    deposits: deposits ?? this.deposits,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'target': target,
    'color': color,
    'deadline': deadline?.toIso8601String(),
    'deposits': [for (final d in deposits) d.toJson()],
  };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
    id: json['id'] as String,
    name: json['name'] as String,
    target: (json['target'] as num).toDouble(),
    color: json['color'] as int,
    deadline: json['deadline'] == null
        ? null
        : DateTime.parse(json['deadline'] as String),
    deposits: [
      for (final d in json['deposits'] as List? ?? [])
        SavingsDeposit.fromJson(d as Map<String, dynamic>),
    ],
  );
}
