import 'package:material_ui/material_ui.dart';

import 'expense_controller.dart';

/// Makes the app's [ExpenseController] available to every screen.
///
/// Widgets that call [ExpenseScope.of] rebuild automatically whenever the
/// ledger changes. Use [ExpenseScope.read] inside callbacks when a rebuild is
/// not needed.
class ExpenseScope extends InheritedNotifier<ExpenseController> {
  const ExpenseScope({
    super.key,
    required ExpenseController controller,
    required super.child,
  }) : super(notifier: controller);

  static ExpenseController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ExpenseScope>();
    assert(scope != null, 'No ExpenseScope found above this widget.');
    return scope!.notifier!;
  }

  static ExpenseController read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<ExpenseScope>();
    final scope = element?.widget as ExpenseScope?;
    assert(scope != null, 'No ExpenseScope found above this widget.');
    return scope!.notifier!;
  }
}
