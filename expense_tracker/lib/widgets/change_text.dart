import 'package:material_ui/material_ui.dart';
import '../utils/comparison.dart';

/// Month-over-month spending change; red when spending grew, green when it
/// shrank. Renders nothing without an earlier month to compare with.
class ChangeText extends StatelessWidget {
  final double current;
  final double previous;
  final double fontSize;

  const ChangeText({
    super.key,
    required this.current,
    required this.previous,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final label = spendingChange(current, previous);
    if (label == null) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = current > previous + 0.005
        ? Colors.red.shade400
        : current < previous - 0.005
        ? (dark ? Colors.green.shade300 : Colors.green.shade700)
        : Theme.of(context).disabledColor;
    return Text(
      label,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );
  }
}
