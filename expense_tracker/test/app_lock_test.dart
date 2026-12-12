import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expense_tracker/services/app_lock.dart';
import 'package:expense_tracker/widgets/app_lock_gate.dart';

class _FakeAuthenticator implements Authenticator {
  bool result;
  int calls = 0;

  _FakeAuthenticator(this.result);

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate() async {
    calls++;
    return result;
  }
}

void main() {
  final locked = find.text('Harcama Takibi kilitli');

  Future<void> pumpGate(
    WidgetTester tester,
    _FakeAuthenticator auth, {
    bool enabled = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppLockGate(
          enabled: enabled,
          authenticator: auth,
          child: const Scaffold(body: Text('kayıtlar')),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('disabled lock never asks', (tester) async {
    final auth = _FakeAuthenticator(false);
    await pumpGate(tester, auth, enabled: false);
    expect(locked, findsNothing);
    expect(auth.calls, 0);
  });

  testWidgets('asks at launch and opens on success', (tester) async {
    final auth = _FakeAuthenticator(true);
    await pumpGate(tester, auth);
    expect(auth.calls, 1);
    expect(locked, findsNothing);
    expect(find.text('kayıtlar'), findsOneWidget);
  });

  testWidgets('failed attempt stays locked; button retries', (tester) async {
    final auth = _FakeAuthenticator(false);
    await pumpGate(tester, auth);
    expect(locked, findsOneWidget);

    auth.result = true;
    await tester.tap(find.text('Kilidi aç'));
    await tester.pump();
    expect(auth.calls, 2);
    expect(locked, findsNothing);
  });

  testWidgets('backgrounding locks, resuming asks again', (tester) async {
    final auth = _FakeAuthenticator(true);
    await pumpGate(tester, auth);

    auth.result = false;
    // inactive alone (e.g. the system auth dialog) must not lock.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(locked, findsNothing);

    final binding = tester.binding;
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    // Frames are off while paused; coming back shows the lock first.
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(locked, findsOneWidget);
    expect(auth.calls, 1);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(auth.calls, 2);
    expect(locked, findsOneWidget);
  });

  testWidgets('turning the lock off unlocks', (tester) async {
    final auth = _FakeAuthenticator(false);
    await pumpGate(tester, auth);
    expect(locked, findsOneWidget);
    await pumpGate(tester, auth, enabled: false);
    expect(locked, findsNothing);
  });
}
