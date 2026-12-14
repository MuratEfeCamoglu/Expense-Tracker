import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../utils/format.dart';
import 'app_card.dart';
import 'motion.dart';

/// Shows how much of the monthly budget the selected month has used.
class BudgetCard extends StatelessWidget {
  final double spent;
  final double budget;
  final String title;

  const BudgetCard({
    super.key,
    required this.spent,
    required this.budget,
    this.title = 'Aylık bütçe',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = spent / budget;
    final over = spent > budget;
    final color = over
        ? Colors.red.shade400
        : ratio >= 0.8
        ? Colors.orange.shade600
        : theme.colorScheme.secondary;
    final hint = theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7);
    final still = reduceMotion(context);
    Widget percent = Text(
      '%${(ratio * 100).round()}',
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
    );
    if (over && !still) {
      percent = percent
          .animate(key: const ValueKey('over'))
          .shake(delay: 400.ms, hz: 4, duration: 500.ms);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: hint)),
              const Spacer(),
              percent,
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            // Fills from empty on first show, then eases between values.
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: still ? null : 0,
                end: ratio.clamp(0, 1).toDouble(),
              ),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
                semanticsLabel: '$title kullanımı',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${formatMoney(spent)} / ${formatMoney(budget)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontFeatures: tabularFigures,
                ),
              ),
              const Spacer(),
              Text(
                over
                    ? '${formatMoney(spent - budget)} aşıldı'
                    : '${formatMoney(budget - spent)} kaldı',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: over ? color : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
