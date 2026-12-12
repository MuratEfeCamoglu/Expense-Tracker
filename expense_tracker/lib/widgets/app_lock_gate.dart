import 'package:material_ui/material_ui.dart';
import '../services/app_lock.dart';

/// Covers [child] with a lock screen at launch and whenever the app comes
/// back from the background, while [enabled].
class AppLockGate extends StatefulWidget {
  final bool enabled;
  final Authenticator authenticator;
  final Widget child;

  const AppLockGate({
    super.key,
    required this.enabled,
    required this.authenticator,
    required this.child,
  });

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  late bool _locked = widget.enabled;
  bool _authenticating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(AppLockGate old) {
    super.didUpdateWidget(old);
    // Turning the lock on in settings doesn't lock the open session.
    if (!widget.enabled && _locked) setState(() => _locked = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enabled) return;
    // Only real backgrounding locks: the system auth dialog itself makes
    // the app inactive.
    final background =
        state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (background && !_authenticating) {
      setState(() => _locked = true);
    } else if (state == AppLifecycleState.resumed && _locked) {
      _unlock();
    }
  }

  Future<void> _unlock() async {
    if (_authenticating || !mounted) return;
    _authenticating = true;
    try {
      final ok = await widget.authenticator.authenticate();
      if (ok && mounted) setState(() => _locked = false);
    } finally {
      _authenticating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        // Kept mounted so state (scroll, open pages) survives a lock.
        ExcludeSemantics(excluding: _locked, child: widget.child),
        if (_locked)
          Positioned.fill(
            child: Material(
              color: theme.scaffoldBackgroundColor,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 56,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Harcama Takibi kilitli',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Kilidi aç'),
                        onPressed: _unlock,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
