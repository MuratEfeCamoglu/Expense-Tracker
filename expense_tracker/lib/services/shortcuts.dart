import 'package:material_ui/material_ui.dart';
import 'package:quick_actions/quick_actions.dart';
import '../screens/add_expense_page.dart';

/// Long-press menu on the launcher icon: jump straight to adding an entry.
Future<void> setUpShortcuts(GlobalKey<NavigatorState> navigator) async {
  const actions = QuickActions();
  await actions.initialize((type) {
    navigator.currentState?.push(
      MaterialPageRoute(
        builder: (_) => AddExpensePage(initialIsIncome: type == 'add_income'),
      ),
    );
  });
  await actions.setShortcutItems(const [
    ShortcutItem(
      type: 'add_expense',
      localizedTitle: 'Harcama ekle',
      icon: 'ic_shortcut_expense',
    ),
    ShortcutItem(
      type: 'add_income',
      localizedTitle: 'Gelir ekle',
      icon: 'ic_shortcut_income',
    ),
  ]);
}
