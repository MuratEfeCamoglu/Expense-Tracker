import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../utils/format.dart';

/// True when the user asked the OS to reduce motion.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

extension Entrance on Widget {
  /// Fades and slides the widget in once, staggered by [index].
  /// A new [id] replays the entrance (e.g. on month change).
  Widget entrance(BuildContext context, {int index = 0, Object? id}) {
    if (reduceMotion(context)) return this;
    return animate(key: id == null ? null : ValueKey(id))
        .fadeIn(delay: (50 * index.clamp(0, 8)).ms, duration: 320.ms)
        .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Money text that counts from its previous value to [value].
class AnimatedMoney extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final String prefix;

  const AnimatedMoney(this.value, {super.key, this.style, this.prefix = ''});

  @override
  Widget build(BuildContext context) {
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
