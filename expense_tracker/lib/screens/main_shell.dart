import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../widgets/motion.dart';
import '../widgets/quick_add_sheet.dart';
import 'add_expense_page.dart';
import 'cash_flow_page.dart';
import 'home_page.dart';
import 'planning_page.dart';
import 'savings_page.dart';

/// Height of the floating tab bar, without its outer margin.
const _barHeight = 64.0;
const _barMargin = 12.0;

/// Top level of the app: one tab per main page, switched from a floating,
/// translucent tab bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// Tabs are built on first visit, then kept with their scroll position.
  final _visited = <int>{0};

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Ana Sayfa', HomePage()),
    (Icons.swap_vert, Icons.swap_vert_circle, 'Gelir-Gider', CashFlowPage()),
    (Icons.savings_outlined, Icons.savings, 'Tasarruf', SavingsPage()),
    (Icons.event_note_outlined, Icons.event_note, 'Planlama', PlanningPage()),
  ];

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Pages lay out their last item and floating button above the bar.
    final pageMedia = media.copyWith(
      padding: media.padding.copyWith(
        bottom: media.padding.bottom + _barHeight + _barMargin,
      ),
    );

    return Scaffold(
      extendBody: true,
      body: MediaQuery(
        data: pageMedia,
        child: Stack(
          children: [
            for (final (i, tab) in _tabs.indexed)
              if (_visited.contains(i))
                Offstage(
                  offstage: i != _index,
                  // Hidden tabs stop their animations.
                  child: TickerMode(
                    enabled: i == _index,
                    child: _TabFade(active: i == _index, child: tab.$4),
                  ),
                ),
          ],
        ),
      ),
      bottomNavigationBar: _FloatingTabBar(
        index: _index,
        onSelected: _select,
        items: [for (final t in _tabs) (t.$1, t.$2, t.$3)],
      ),
    );
  }
}

/// Round add button in the middle of the tab bar: grows into the add page
/// on tap, opens quick add on long press.
class _AddButton extends StatefulWidget {
  const _AddButton();

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final still = reduceMotion(context);
    const size = _barHeight - 16;
    return Semantics(
      button: true,
      label: 'Kayıt ekle',
      onLongPressHint: 'Hızlı ekle',
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: GestureDetector(
          onLongPress: () {
            HapticFeedback.mediumImpact();
            showQuickAdd(context);
          },
          child: AnimatedScale(
            scale: _down ? 0.88 : 1,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            // Soft glow in the button's own hue, not a gray shadow.
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              // Container transform: the button grows into the add page.
              child: OpenContainer(
                transitionDuration: const Duration(milliseconds: 450),
                closedShape: const CircleBorder(),
                closedElevation: 0,
                closedColor: accent,
                openColor: theme.scaffoldBackgroundColor,
                middleColor: theme.scaffoldBackgroundColor,
                openBuilder: (context, _) => AddExpensePage(
                  initialDate: context.read<ExpenseProvider>().selectedDate,
                ),
                closedBuilder: (context, open) => InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    open();
                  },
                  child: SizedBox.square(
                    dimension: size,
                    child: AnimatedRotation(
                      turns: _down ? 0.125 : 0,
                      duration: still
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        Icons.add_rounded,
                        size: 28,
                        color: theme.colorScheme.onSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and lifts a tab in each time it becomes the active one.
class _TabFade extends StatefulWidget {
  final bool active;
  final Widget child;

  const _TabFade({required this.active, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(_TabFade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

class _FloatingTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelected;
  final List<(IconData, IconData, String)> items;

  const _FloatingTabBar({
    required this.index,
    required this.onSelected,
    required this.items,
  });

  /// Tab index the add button sits before.
  int get middle => items.length ~/ 2;

  /// Last slot index: one per tab plus the add button.
  int get slots => items.length;

  /// Slot a tab occupies, skipping the add button's.
  int _slot(int tab) => tab < middle ? tab : tab + 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.secondary;
    final still = reduceMotion(context);

    return SafeArea(
      minimum: const EdgeInsets.only(bottom: _barMargin),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_barHeight / 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.4 : 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_barHeight / 2),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: _barHeight,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (dark ? const Color(0xFF2C2C2E) : Colors.white)
                      .withValues(alpha: dark ? 0.78 : 0.82),
                  borderRadius: BorderRadius.circular(_barHeight / 2),
                  border: Border.all(
                    color: (dark ? Colors.white : Colors.black).withValues(
                      alpha: 0.08,
                    ),
                    width: 0.5,
                  ),
                ),
                child: Stack(
                  children: [
                    // Pill sliding under the selected tab.
                    AnimatedAlign(
                      alignment: Alignment(-1 + 2 * _slot(index) / slots, 0),
                      duration: still
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      child: FractionallySizedBox(
                        widthFactor: 1 / (slots + 1),
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: dark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(
                              (_barHeight - 12) / 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (i, (icon, selectedIcon, label))
                            in items.indexed) ...[
                          if (i == middle)
                            const Expanded(child: Center(child: _AddButton())),
                          Expanded(
                            child: _TabButton(
                              icon: i == index ? selectedIcon : icon,
                              label: label,
                              selected: i == index,
                              onTap: () => onSelected(i),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected
        ? scheme.secondary
        : scheme.primary.withValues(alpha: 0.5);
    final still = reduceMotion(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
