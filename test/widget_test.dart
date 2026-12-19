import 'package:flutter_application_1/app.dart';
import 'package:flutter_application_1/data/transaction_repository.dart';
import 'package:flutter_application_1/models/app_settings.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/state/expense_controller.dart';
import 'package:flutter_application_1/widgets/budget_card.dart';
import 'package:flutter_application_1/widgets/transaction_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/test_harness.dart';

String textOfKey(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(Key(key))).data!;
}

Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> openAddForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Add transaction'));
  await tester.pumpAndSettle();
}

/// Unfocuses any text field, scrolls [finder] into view, then taps it.
///
/// Unfocusing first prevents the scroll view's "keep the focused field
/// visible" logic from undoing the scroll while validation errors change the
/// form's height.
Future<void> tapWhenVisible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> selectCategory(WidgetTester tester, String label) async {
  await tapWhenVisible(tester, find.widgetWithText(ChoiceChip, label));
}

Future<void> tapSaveTransaction(WidgetTester tester) async {
  await tapWhenVisible(tester, find.text('Save transaction'));
}

Future<void> tapCalendarDay(WidgetTester tester, String dateKey) async {
  final cell = find.byKey(ValueKey('calendar-day-$dateKey'));
  await tester.ensureVisible(cell);
  await tester.pumpAndSettle();
  await tester.tap(cell);
  await tester.pumpAndSettle();
}

/// Fixture with three transactions on Dec 18 and one on Dec 17, 2026.
FakeTransactionRepository calendarRepository() {
  return FakeTransactionRepository(
    transactions: [
      makeTransaction(
        id: 't1',
        amountCentavos: 25050,
        categoryId: 'expense_food',
        note: 'Lunch with team',
        createdAt: DateTime(2026, 12, 18, 9),
      ),
      makeTransaction(
        id: 't2',
        amountCentavos: 5000,
        categoryId: 'expense_transport',
        note: 'Jeepney fare',
        createdAt: DateTime(2026, 12, 18, 9, 5),
      ),
      makeTransaction(
        id: 't3',
        type: TransactionType.income,
        amountCentavos: 500000,
        categoryId: 'income_salary',
        note: 'December pay',
        createdAt: DateTime(2026, 12, 18, 9, 10),
      ),
      makeTransaction(
        id: 't4',
        amountCentavos: 120000,
        categoryId: 'expense_groceries',
        note: 'Weekly market',
        date: DateTime(2026, 12, 17),
        createdAt: DateTime(2026, 12, 17, 18),
      ),
    ],
  );
}

void main() {
  testWidgets('shows an empty month and adds an expense after validation', (
    tester,
  ) async {
    final harness = await pumpPesoTrack(tester);

    expect(find.text('No transactions this month'), findsOneWidget);
    expect(find.text('No budget set yet'), findsOneWidget);
    expect(find.text('Set budget'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '₱0.00');
    expect(textOfKey(tester, 'summary-income-value'), '₱0.00');
    expect(textOfKey(tester, 'summary-expense-value'), '₱0.00');

    await openAddForm(tester);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);

    await tapSaveTransaction(tester);
    expect(find.text('Enter an amount.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);
    expect(harness.repository.snapshot.transactions, isEmpty);

    await tester.enterText(find.byKey(const Key('amount-field')), '0');
    await tapSaveTransaction(tester);
    expect(find.text('Amount must be greater than zero.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amount-field')), '250.50');
    await tester.enterText(
      find.byKey(const Key('note-field')),
      'Lunch with team',
    );
    await selectCategory(tester, 'Food & Dining');
    expect(find.text('Choose a category.'), findsNothing);

    await tapSaveTransaction(tester);

    expect(find.text('Transaction saved'), findsOneWidget);
    expect(find.text('No transactions this month'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(TransactionTile),
        matching: find.text('-₱250.50'),
      ),
      findsOneWidget,
    );
    expect(find.text('Dec 18 · Lunch with team'), findsOneWidget);
    expect(find.text('Food & Dining'), findsNWidgets(2));
    expect(textOfKey(tester, 'summary-balance-value'), '-₱250.50');
    expect(textOfKey(tester, 'summary-income-value'), '₱0.00');
    expect(textOfKey(tester, 'summary-expense-value'), '₱250.50');

    final saved = harness.repository.snapshot.transactions.single;
    expect(saved.type, TransactionType.expense);
    expect(saved.amountCentavos, 25050);
    expect(saved.categoryId, 'expense_food');
    expect(saved.note, 'Lunch with team');
    expect(saved.date, DateTime(2026, 12, 18));
    expect(harness.controller.transactions, hasLength(1));
  });

  testWidgets('records income without counting it as spending or budget use', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      settings: const AppSettings(monthlyBudgetCentavos: 100000),
    );
    final harness = await pumpPesoTrack(tester, repository: repository);

    expect(find.text('Spent ₱0.00 of ₱1,000.00'), findsOneWidget);
    expect(find.text('₱1,000.00 left'), findsOneWidget);
    expect(find.text('0% used'), findsOneWidget);

    await openAddForm(tester);
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Salary'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Food & Dining'), findsNothing);

    await tester.enterText(find.byKey(const Key('amount-field')), '500');
    await selectCategory(tester, 'Salary');
    await tester.enterText(find.byKey(const Key('note-field')), 'Payday');
    await tapSaveTransaction(tester);

    expect(find.text('+₱500.00'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '₱500.00');
    expect(textOfKey(tester, 'summary-income-value'), '₱500.00');
    expect(textOfKey(tester, 'summary-expense-value'), '₱0.00');

    // Income must not change the budget or the spending breakdown.
    expect(find.text('Spent ₱0.00 of ₱1,000.00'), findsOneWidget);
    expect(find.text('₱1,000.00 left'), findsOneWidget);
    expect(find.text('0% used'), findsOneWidget);
    expect(
      find.text('No expenses recorded for this month yet.'),
      findsOneWidget,
    );

    final saved = harness.repository.snapshot.transactions.single;
    expect(saved.type, TransactionType.income);
    expect(saved.categoryId, 'income_salary');
    expect(saved.amountCentavos, 50000);
  });

  testWidgets('sets, edits, and removes the monthly budget', (tester) async {
    final harness = await pumpPesoTrack(tester);

    await tester.ensureVisible(find.text('Set budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set budget'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('budget-amount-field')), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a budget amount.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('budget-amount-field')), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Budget must be greater than zero.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('budget-amount-field')),
      '5000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('budget-amount-field')), findsNothing);
    expect(find.text('Budget saved'), findsOneWidget);
    expect(find.text('Spent ₱0.00 of ₱5,000.00'), findsOneWidget);
    expect(find.text('₱5,000.00 left'), findsOneWidget);
    expect(find.text('0% used'), findsOneWidget);
    expect(harness.controller.monthlyBudgetCentavos, 500000);

    await tester.ensureVisible(find.byTooltip('Edit budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit budget'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextFormField>(
      find.byKey(const Key('budget-amount-field')),
    );
    expect(field.controller?.text, '5000.00');
    await tester.enterText(
      find.byKey(const Key('budget-amount-field')),
      '4000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Spent ₱0.00 of ₱4,000.00'), findsOneWidget);
    expect(find.text('₱4,000.00 left'), findsOneWidget);
    expect(harness.controller.monthlyBudgetCentavos, 400000);

    await tester.ensureVisible(find.byTooltip('Edit budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Budget removed'), findsOneWidget);
    expect(find.text('No budget set yet'), findsOneWidget);
    expect(harness.controller.monthlyBudgetCentavos, isNull);
  });

  testWidgets('shows over-budget status when expenses exceed the limit', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      transactions: [makeTransaction(id: 'e1', amountCentavos: 125000)],
      settings: const AppSettings(monthlyBudgetCentavos: 100000),
    );
    await pumpPesoTrack(tester, repository: repository);

    expect(find.text('Spent ₱1,250.00 of ₱1,000.00'), findsOneWidget);
    expect(find.text('Over budget by ₱250.00'), findsOneWidget);
    expect(find.text('125% used'), findsOneWidget);

    final bar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byType(BudgetCard),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(bar.value, 1.0);
  });

  testWidgets('searches, filters, and deletes transactions with undo', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      transactions: [
        makeTransaction(
          id: 't1',
          amountCentavos: 25050,
          categoryId: 'expense_food',
          note: 'Lunch with team',
          createdAt: DateTime(2026, 12, 18, 9),
        ),
        makeTransaction(
          id: 't2',
          amountCentavos: 5000,
          categoryId: 'expense_transport',
          note: 'Jeepney fare',
          createdAt: DateTime(2026, 12, 18, 9, 5),
        ),
        makeTransaction(
          id: 't3',
          type: TransactionType.income,
          amountCentavos: 500000,
          categoryId: 'income_salary',
          note: 'December pay',
          createdAt: DateTime(2026, 12, 18, 9, 10),
        ),
        makeTransaction(
          id: 't4',
          amountCentavos: 120000,
          categoryId: 'expense_groceries',
          note: 'Weekly market',
          date: DateTime(2026, 12, 17),
          createdAt: DateTime(2026, 12, 17, 18),
        ),
      ],
    );
    final harness = await pumpPesoTrack(tester, repository: repository);

    await goToTab(tester, 'Transactions');
    expect(find.text('4 transactions'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('3 entries'), findsOneWidget);
    expect(find.text('1 entry'), findsOneWidget);

    final search = find.byKey(const Key('transactions-search-field'));
    await tester.enterText(search, 'lunch');
    await tester.pumpAndSettle();
    expect(find.text('1 transaction'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    expect(find.text('Transport'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('4 transactions'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
    await tester.pumpAndSettle();
    expect(find.text('1 transaction'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Food & Dining'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Expenses'));
    await tester.pumpAndSettle();
    expect(find.text('3 transactions'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    expect(find.text('Food & Dining'), findsOneWidget);

    await tester.enterText(search, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching transactions'), findsOneWidget);
    expect(find.text('Try a different search or filter.'), findsOneWidget);

    await tester.ensureVisible(find.text('Clear filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('4 transactions'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
          .selected,
      isTrue,
    );
    final searchField = tester.widget<TextField>(search);
    expect(searchField.controller?.text, '');

    final dismissible = find.byKey(const ValueKey('transaction-dismiss-t1'));
    await tester.ensureVisible(dismissible);
    await tester.pumpAndSettle();
    await tester.drag(dismissible, const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('Food & Dining'), findsNothing);
    expect(find.text('3 transactions'), findsOneWidget);
    expect(
      harness.repository.snapshot.transactions.map((item) => item.id),
      isNot(contains('t1')),
    );
    expect(
      harness.controller.transactions.map((item) => item.id),
      isNot(contains('t1')),
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction restored'), findsOneWidget);
    expect(find.text('4 transactions'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(
      harness.repository.snapshot.transactions.map((item) => item.id),
      contains('t1'),
    );
    expect(harness.repository.snapshot.transactions, hasLength(4));
  });

  testWidgets('edits a transaction and deletes it with undo from the form', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      transactions: [
        makeTransaction(id: 'e1', amountCentavos: 25000, note: 'Lunch'),
      ],
    );
    final harness = await pumpPesoTrack(tester, repository: repository);

    final tile = find.byKey(const ValueKey('transaction-tile-e1'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.text('Edit transaction'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('amount-field')))
          .controller
          ?.text,
      '250.00',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('note-field')))
          .controller
          ?.text,
      'Lunch',
    );
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Food & Dining'))
          .selected,
      isTrue,
    );
    expect(find.text('December 18, 2026'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amount-field')), '300');
    await tester.enterText(
      find.byKey(const Key('note-field')),
      'Lunch updated',
    );
    final saveChanges = find.text('Save changes');
    await tester.ensureVisible(saveChanges);
    await tester.pumpAndSettle();
    await tester.tap(saveChanges);
    await tester.pumpAndSettle();

    expect(find.text('Transaction updated'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('transaction-tile-e1')),
        matching: find.text('-₱300.00'),
      ),
      findsOneWidget,
    );
    expect(textOfKey(tester, 'summary-balance-value'), '-₱300.00');
    expect(find.text('Dec 18 · Lunch updated'), findsOneWidget);
    final updated = harness.repository.snapshot.transactions.single;
    expect(updated.id, 'e1');
    expect(updated.amountCentavos, 30000);
    expect(updated.note, 'Lunch updated');
    expect(harness.repository.saveCount, 1);

    // Let the "Transaction updated" snackbar time out so it does not cover
    // the delete button at the bottom of the form.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final updatedTile = find.byKey(const ValueKey('transaction-tile-e1'));
    await tester.ensureVisible(updatedTile);
    await tester.pumpAndSettle();
    await tester.tap(updatedTile);
    await tester.pumpAndSettle();

    await tapWhenVisible(tester, find.text('Delete transaction'));
    expect(find.text('Delete transaction?'), findsOneWidget);
    expect(
      find.textContaining('Food & Dining expense of ₱300.00'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('No transactions this month'), findsOneWidget);
    expect(harness.repository.snapshot.transactions, isEmpty);
    expect(textOfKey(tester, 'summary-balance-value'), '₱0.00');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction restored'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('transaction-tile-e1')),
        matching: find.text('-₱300.00'),
      ),
      findsOneWidget,
    );
    expect(textOfKey(tester, 'summary-balance-value'), '-₱300.00');
    expect(harness.repository.snapshot.transactions, hasLength(1));
    expect(harness.controller.transactions, hasLength(1));
  });

  testWidgets('navigates months and shares the selected month across tabs', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      transactions: [
        makeTransaction(
          id: 'nov',
          amountCentavos: 70000,
          categoryId: 'expense_groceries',
          date: DateTime(2026, 11, 10),
          createdAt: DateTime(2026, 11, 10, 10),
        ),
        makeTransaction(
          id: 'dec-expense',
          amountCentavos: 10000,
          categoryId: 'expense_transport',
          date: DateTime(2026, 12, 5),
          createdAt: DateTime(2026, 12, 5, 10),
        ),
        makeTransaction(
          id: 'dec-income',
          type: TransactionType.income,
          amountCentavos: 50000,
          categoryId: 'income_salary',
          date: DateTime(2026, 12, 18),
          createdAt: DateTime(2026, 12, 18, 9),
        ),
      ],
    );
    await pumpPesoTrack(tester, repository: repository);

    expect(find.text('December 2026'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '₱400.00');
    expect(textOfKey(tester, 'summary-income-value'), '₱500.00');
    expect(textOfKey(tester, 'summary-expense-value'), '₱100.00');
    var nextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(nextButton.onPressed, isNull);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '-₱700.00');
    expect(textOfKey(tester, 'summary-income-value'), '₱0.00');
    expect(textOfKey(tester, 'summary-expense-value'), '₱700.00');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('transaction-tile-nov')),
        matching: find.text('-₱700.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('Groceries'), findsNWidgets(2));
    expect(find.text('December pay'), findsNothing);
    nextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(nextButton.onPressed, isNotNull);

    await goToTab(tester, 'Transactions');
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);

    await goToTab(tester, 'Overview');
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '₱400.00');
    nextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(nextButton.onPressed, isNull);
  });

  testWidgets('erases all data from Settings after confirmation', (
    tester,
  ) async {
    final repository = FakeTransactionRepository(
      transactions: [makeTransaction(id: 'e1')],
      settings: const AppSettings(monthlyBudgetCentavos: 100000),
    );
    final harness = await pumpPesoTrack(tester, repository: repository);

    await goToTab(tester, 'Settings');
    expect(find.text('₱1,000.00 per month'), findsOneWidget);
    expect(
      find.text('Delete 1 transaction and your monthly budget.'),
      findsOneWidget,
    );

    final eraseTile = find.byKey(const Key('erase-data-tile'));
    await tester.ensureVisible(eraseTile);
    await tester.pumpAndSettle();
    await tester.tap(eraseTile);
    await tester.pumpAndSettle();
    expect(find.text('Erase all data?'), findsOneWidget);
    expect(
      find.text(
        'This permanently deletes 1 transaction and your monthly budget. '
        'This cannot be undone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(harness.controller.transactions, hasLength(1));
    expect(harness.controller.monthlyBudgetCentavos, 100000);

    await tester.tap(eraseTile);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Erase everything'));
    await tester.pumpAndSettle();

    expect(find.text('All data erased'), findsOneWidget);
    expect(harness.repository.snapshot.transactions, isEmpty);
    expect(harness.repository.snapshot.settings.monthlyBudgetCentavos, isNull);
    expect(harness.controller.hasAnyData, isFalse);
    expect(find.text('No budget set'), findsOneWidget);
    expect(tester.widget<ListTile>(eraseTile).enabled, isFalse);

    await goToTab(tester, 'Overview');
    expect(find.text('No transactions this month'), findsOneWidget);
    expect(find.text('No budget set yet'), findsOneWidget);
    expect(textOfKey(tester, 'summary-balance-value'), '₱0.00');
  });

  testWidgets('allows backdating a transaction with the date picker', (
    tester,
  ) async {
    final harness = await pumpPesoTrack(tester);

    await openAddForm(tester);
    await tester.enterText(find.byKey(const Key('amount-field')), '80');
    await selectCategory(tester, 'Transport');
    await tester.enterText(find.byKey(const Key('note-field')), 'Bus fare');

    final dateField = find.byKey(const Key('date-field'));
    await tester.ensureVisible(dateField);
    await tester.pumpAndSettle();
    await tester.tap(dateField);
    await tester.pumpAndSettle();

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('December 15, 2026'), findsOneWidget);

    await tapSaveTransaction(tester);
    expect(find.text('Transaction saved'), findsOneWidget);
    expect(find.text('Dec 15 · Bus fare'), findsOneWidget);

    final saved = harness.repository.snapshot.transactions.single;
    expect(saved.date, DateTime(2026, 12, 15));
    expect(saved.amountCentavos, 8000);
  });

  testWidgets('keeps saved data when the app is opened again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firstController = ExpenseController(
      SharedPreferencesTransactionRepository(preferences),
      clock: () => fixedTestNow,
    );
    await firstController.load();
    await tester.pumpWidget(PesoTrackApp(controller: firstController));
    await tester.pumpAndSettle();

    await openAddForm(tester);
    await tester.enterText(find.byKey(const Key('amount-field')), '125.00');
    await selectCategory(tester, 'Transport');
    await tester.enterText(find.byKey(const Key('note-field')), 'Jeepney');
    await tapSaveTransaction(tester);
    expect(
      find.descendant(
        of: find.byType(TransactionTile),
        matching: find.text('-₱125.00'),
      ),
      findsOneWidget,
    );

    // Let the snackbar finish, then tear down the first app instance.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    firstController.dispose();

    final secondController = ExpenseController(
      SharedPreferencesTransactionRepository(preferences),
      clock: () => fixedTestNow,
    );
    await secondController.load();
    addTearDown(secondController.dispose);

    await tester.pumpWidget(PesoTrackApp(controller: secondController));
    await tester.pumpAndSettle();

    expect(secondController.transactions, hasLength(1));
    expect(secondController.transactions.single.note, 'Jeepney');
    expect(secondController.transactions.single.amountCentavos, 12500);
    expect(
      find.descendant(
        of: find.byType(TransactionTile),
        matching: find.text('-₱125.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('Dec 18 · Jeepney'), findsOneWidget);
  });

  testWidgets(
    'calendar highlights transaction days and narrows the list to a selected day',
    (tester) async {
      await pumpPesoTrack(tester, repository: calendarRepository());
      await goToTab(tester, 'Transactions');

      expect(find.byKey(const Key('transactions-calendar')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-18')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-17')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-16')),
        findsNothing,
      );
      expect(find.byKey(const Key('selected-day-summary')), findsNothing);

      await tapCalendarDay(tester, '2026-12-18');

      expect(find.byKey(const Key('selected-day-summary')), findsOneWidget);
      expect(find.text('Friday, Dec 18, 2026'), findsOneWidget);
      expect(
        find.text('3 entries · ₱300.50 spent · ₱5,000.00 received'),
        findsOneWidget,
      );
      expect(find.text('3 transactions'), findsOneWidget);
      expect(find.text('Today'), findsNothing);
      expect(find.byKey(const ValueKey('transaction-tile-t1')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t2')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t3')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t4')), findsNothing);

      // Tapping the selected day again returns to the whole month.
      await tapCalendarDay(tester, '2026-12-18');
      expect(find.byKey(const Key('selected-day-summary')), findsNothing);
      expect(find.text('4 transactions'), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t4')), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
    },
  );

  testWidgets('calendar disables future dates', (tester) async {
    await pumpPesoTrack(tester, repository: calendarRepository());
    await goToTab(tester, 'Transactions');

    final todayCell = tester.widget<InkWell>(
      find.byKey(const ValueKey('calendar-day-2026-12-18')),
    );
    final pastCell = tester.widget<InkWell>(
      find.byKey(const ValueKey('calendar-day-2026-12-17')),
    );
    final futureCell = tester.widget<InkWell>(
      find.byKey(const ValueKey('calendar-day-2026-12-19')),
    );
    expect(todayCell.onTap, isNotNull);
    expect(pastCell.onTap, isNotNull);
    expect(futureCell.onTap, isNull);

    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-12-19')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selected-day-summary')), findsNothing);
    expect(find.textContaining('No transactions on'), findsNothing);
  });

  testWidgets('opens an empty past day and pre-dates a transaction for it', (
    tester,
  ) async {
    final repository = FakeTransactionRepository();
    final harness = await pumpPesoTrack(tester, repository: repository);
    await goToTab(tester, 'Transactions');

    expect(find.text('No transactions this month'), findsOneWidget);
    await tapCalendarDay(tester, '2026-12-15');

    expect(find.text('Tuesday, Dec 15, 2026'), findsOneWidget);
    expect(find.text('0 entries'), findsOneWidget);
    expect(find.text('No transactions on December 15'), findsOneWidget);
    expect(find.text('Add for this day'), findsOneWidget);

    await tester.ensureVisible(find.text('Add for this day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add for this day'));
    await tester.pumpAndSettle();

    expect(find.text('Add transaction'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('date-field')))
          .controller
          ?.text,
      'December 15, 2026',
    );

    await tester.enterText(find.byKey(const Key('amount-field')), '320');
    await selectCategory(tester, 'Food & Dining');
    await tester.enterText(find.byKey(const Key('note-field')), 'Merienda');
    await tapSaveTransaction(tester);

    expect(find.text('Transaction saved'), findsOneWidget);
    expect(find.text('Tuesday, Dec 15, 2026'), findsOneWidget);
    expect(find.text('1 entry · ₱320.00 spent'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-activity-2026-12-15')),
      findsOneWidget,
    );
    expect(find.text('Merienda'), findsOneWidget);
    expect(find.byType(TransactionTile), findsOneWidget);
    expect(find.text('No transactions this month'), findsNothing);

    final saved = harness.repository.snapshot.transactions.single;
    expect(saved.date, DateTime(2026, 12, 15));
    expect(saved.amountCentavos, 32000);
    expect(
      harness.controller
          .dailyActivityForMonth(DateTime(2026, 12))[DateTime(2026, 12, 15)]
          ?.transactionCount,
      1,
    );
  });

  testWidgets(
    'combines the selected day with search and filters, clearing them independently',
    (tester) async {
      await pumpPesoTrack(tester, repository: calendarRepository());
      await goToTab(tester, 'Transactions');

      await tapCalendarDay(tester, '2026-12-18');
      expect(find.text('3 transactions'), findsOneWidget);

      await tapWhenVisible(tester, find.widgetWithText(ChoiceChip, 'Income'));
      expect(find.text('1 transaction'), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t3')), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t1')), findsNothing);
      // Highlights still reflect every transaction in the month.
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-17')),
        findsOneWidget,
      );
      expect(
        find.text('3 entries · ₱300.50 spent · ₱5,000.00 received'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('transactions-search-field')),
        'lunch',
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
      expect(
        find.text('3 entries · ₱300.50 spent · ₱5,000.00 received'),
        findsOneWidget,
      );

      await tapWhenVisible(tester, find.text('Clear filters'));
      expect(find.text('3 transactions'), findsOneWidget);
      expect(find.text('Friday, Dec 18, 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t1')), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('transactions-search-field')),
            )
            .controller
            ?.text,
        '',
      );

      await tapWhenVisible(tester, find.text('Show all days'));
      expect(find.byKey(const Key('selected-day-summary')), findsNothing);
      expect(find.text('4 transactions'), findsOneWidget);
      expect(find.byKey(const ValueKey('transaction-tile-t4')), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'keeps the selected day across tabs and resets it on month change',
    (tester) async {
      final repository = FakeTransactionRepository(
        transactions: [
          makeTransaction(
            id: 'dec17',
            amountCentavos: 120000,
            categoryId: 'expense_groceries',
            note: 'Weekly market',
            date: DateTime(2026, 12, 17),
            createdAt: DateTime(2026, 12, 17, 18),
          ),
          makeTransaction(
            id: 'nov20',
            amountCentavos: 70000,
            categoryId: 'expense_food',
            note: 'November dinner',
            date: DateTime(2026, 11, 20),
            createdAt: DateTime(2026, 11, 20, 19),
          ),
        ],
      );
      await pumpPesoTrack(tester, repository: repository);
      await goToTab(tester, 'Transactions');

      await tapCalendarDay(tester, '2026-12-17');
      expect(find.text('Thursday, Dec 17, 2026'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-17')),
        findsOneWidget,
      );

      await goToTab(tester, 'Overview');
      await goToTab(tester, 'Transactions');
      expect(find.text('Thursday, Dec 17, 2026'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('transaction-tile-dec17')),
        findsOneWidget,
      );

      await tapWhenVisible(tester, find.byTooltip('Previous month'));

      expect(find.text('November 2026'), findsOneWidget);
      expect(find.byKey(const Key('selected-day-summary')), findsNothing);
      expect(
        find.byKey(const ValueKey('transaction-tile-dec17')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('transaction-tile-nov20')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-11-20')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('calendar-activity-2026-12-17')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('calendar-day-2026-12-17')),
        findsNothing,
      );
      expect(find.text('1 transaction'), findsOneWidget);
    },
  );

  testWidgets('keeps the selected day through swipe-delete and Undo', (
    tester,
  ) async {
    final harness = await pumpPesoTrack(
      tester,
      repository: calendarRepository(),
    );
    await goToTab(tester, 'Transactions');

    await tapCalendarDay(tester, '2026-12-17');
    expect(find.text('Thursday, Dec 17, 2026'), findsOneWidget);
    expect(find.text('1 entry · ₱1,200.00 spent'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-activity-2026-12-17')),
      findsOneWidget,
    );

    final dismissible = find.byKey(const ValueKey('transaction-dismiss-t4'));
    await tester.ensureVisible(dismissible);
    await tester.pumpAndSettle();
    await tester.drag(dismissible, const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('Thursday, Dec 17, 2026'), findsOneWidget);
    expect(find.text('0 entries'), findsOneWidget);
    expect(find.text('No transactions on December 17'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-activity-2026-12-17')),
      findsNothing,
    );
    expect(
      harness.repository.snapshot.transactions.map((item) => item.id),
      isNot(contains('t4')),
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction restored'), findsOneWidget);
    expect(find.text('Thursday, Dec 17, 2026'), findsOneWidget);
    expect(find.text('1 entry · ₱1,200.00 spent'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-activity-2026-12-17')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('transaction-tile-t4')), findsOneWidget);
    expect(
      harness.repository.snapshot.transactions.map((item) => item.id),
      contains('t4'),
    );
  });
}
