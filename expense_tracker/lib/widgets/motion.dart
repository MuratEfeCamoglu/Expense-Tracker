import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../utils/format.dart';

/// True when the user asked the OS to reduce motion.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// How a card arrives: each page uses its own so they feel distinct.
enum EntranceStyle {
  /// Rises from slightly below.
  rise,

  /// Grows from slightly smaller with a soft overshoot.
  pop,

  /// Slides in from the side.
  slide,
}

extension Entrance on Widget {
  /// Fades the widget in once, staggered by [index], moving as [style] says.
  /// A new [id] replays the entrance (e.g. on month change).
  Widget entrance(
    BuildContext context, {
    int index = 0,
    Object? id,
    EntranceStyle style = EntranceStyle.rise,
  }) {
    if (reduceMotion(context)) return this;
    final delay = (50 * index.clamp(0, 8)).ms;
    final a = animate(
      key: id == null ? null : ValueKey(id),
    ).fadeIn(delay: delay, duration: 320.ms);
    return switch (style) {
      EntranceStyle.rise => a.slideY(
        begin: 0.12,
        end: 0,
        curve: Curves.easeOutCubic,
      ),
      EntranceStyle.pop => a.scale(
        begin: const Offset(0.92, 0.92),
        duration: 450.ms,
        curve: Curves.easeOutBack,
      ),
      EntranceStyle.slide => a.slideX(
        begin: index.isEven ? -0.06 : 0.06,
        end: 0,
        duration: 380.ms,
        curve: Curves.easeOutCubic,
      ),
    };
  }

  /// Bobs gently up and down a few times after appearing, then rests.
  Widget floating(BuildContext context) {
    if (reduceMotion(context)) return this;
    return animate(
      onPlay: (c) => c.repeat(reverse: true, count: 4),
    ).moveY(begin: -4, end: 4, duration: 1600.ms, curve: Curves.easeInOut);
  }
}

/// Confirmation for a finished save: a check that pops in beside [text].
SnackBar successSnackBar(String text, {SnackBarAction? action}) => SnackBar(
  action: action,
  content: Row(
    children: [
      const Icon(
        Icons.check_circle_rounded,
        color: Color(0xFF30D158),
        size: 20,
      ).animate().scale(
        begin: const Offset(0.4, 0.4),
        duration: 400.ms,
        curve: Curves.easeOutBack,
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(text)),
    ],
  ),
);

/// Money text that counts from its previous value to [value].
class AnimatedMoney extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final String prefix;

  const AnimatedMoney(this.value, {super.key, this.style, this.prefix = ''});

  @override
  Widget build(BuildContext context) {
    final style = (this.style ?? const TextStyle()).copyWith(
      fontFeatures: tabularFigures,
    );
    if (reduceMotion(context)) {
      return Text('$prefix${formatMoney(value)}', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '$prefix${formatMoney(v)}',
        style: style,
        semanticsLabel: '$prefix${formatMoney(value)}',
      ),
    );
  }
}

/// Shrinks its child slightly while pressed.
class Pressable extends StatefulWidget {
  final Widget child;
  const Pressable({super.key, required this.child});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
