import 'package:material_ui/material_ui.dart';
import '../utils/format.dart';
import 'motion.dart';

/// Corner radius of every card surface.
const cardRadius = BorderRadius.all(Radius.circular(16));

/// Card fill with depth from shadows, not borders: in light mode a hairline
/// ring, a lift and an ambient layer; in dark mode, where shadows vanish, a
/// faint white ring.
BoxDecoration cardDecoration(BuildContext context) {
  final theme = Theme.of(context);
  return BoxDecoration(
    color: theme.cardColor,
    borderRadius: cardRadius,
    boxShadow: theme.brightness == Brightness.dark
        ? const [BoxShadow(color: Color(0x14FFFFFF), spreadRadius: 1)]
        : const [
            BoxShadow(color: Color(0x0F000000), spreadRadius: 1),
            BoxShadow(
              color: Color(0x0F000000),
              offset: Offset(0, 1),
              blurRadius: 2,
              spreadRadius: -1,
            ),
            BoxShadow(
              color: Color(0x0A000000),
              offset: Offset(0, 2),
              blurRadius: 4,
            ),
          ],
  );
}

/// Rounded surface used by the overview pages.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Washes the card with a soft gradient of this colour (hero cards).
  final Color? tint;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: cardDecoration(context),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: tint == null
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tint!.withValues(alpha: 0.22),
                      tint!.withValues(alpha: 0.04),
                    ],
                  ),
                ),
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    // Tappable cards give a little under the finger.
    return onTap == null ? card : Pressable(child: card);
  }
}

/// Small muted label over a bold value.
class StatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final CrossAxisAlignment alignment;

  const StatCell({
    super.key,
    required this.label,
    required this.value,
    this.color,
    this.alignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: mutedColor(context))),
        const SizedBox(height: 4),
        FittedBox(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
              fontFeatures: tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

/// Heading above a group of cards.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Text(
            upperTr(text),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: mutedColor(context),
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// Centered hint for pages with nothing to show yet.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        children: [
          Icon(
            icon,
            size: 48,
            color: Theme.of(context).disabledColor,
          ).floating(context),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: mutedColor(context)),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

Color? mutedColor(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.7);
