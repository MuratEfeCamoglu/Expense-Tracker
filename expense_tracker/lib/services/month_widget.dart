import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';

/// Texts shown by the Android home screen widget.
@immutable
class MonthWidgetData {
  final String title;
  final String spent;

  /// Null when no monthly budget is set.
  final String? budget;
  final bool over;

  const MonthWidgetData({
    required this.title,
    required this.spent,
    this.budget,
    this.over = false,
  });

  @override
  bool operator ==(Object other) =>
      other is MonthWidgetData &&
      other.title == title &&
      other.spent == spent &&
      other.budget == budget &&
      other.over == over;

  @override
  int get hashCode => Object.hash(title, spent, budget, over);
}

MonthWidgetData monthWidgetData(ExpenseProvider provider, DateTime now) {
  final spent = provider.getTotalForMonth(now.month, now.year);
  final budget = provider.monthlyBudget;
  final left = budget == null ? null : budget - spent;
  return MonthWidgetData(
    title: DateFormat('MMMM y', 'tr_TR').format(now),
    spent: formatMoney(spent),
    budget: switch (left) {
      null => null,
      >= 0 => '${formatMoney(left)} kaldı / ${formatMoney(budget!)}',
      _ => '${formatMoney(-left)} aşıldı / ${formatMoney(budget!)}',
    },
    over: left != null && left < 0,
  );
}

/// Pushes [monthWidgetData] to the native widget whenever it changes.
class MonthWidgetUpdater {
  static const _channel = MethodChannel('expense_tracker/month_widget');
  MonthWidgetData? _last;

  Future<void> call(ExpenseProvider provider) async {
    if (!provider.prefsLoaded) return;
    final data = monthWidgetData(provider, DateTime.now());
    if (data == _last) return;
    _last = data;
    try {
      await _channel.invokeMethod('update', {
        'title': data.title,
        'spent': data.spent,
        'budget': data.budget,
        'over': data.over,
      });
    } on MissingPluginException {
      // Only the Android app registers the channel.
    } on PlatformException catch (e) {
      debugPrint('Month widget update failed: $e');
    }
  }
}
