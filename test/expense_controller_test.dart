import 'package:flutter_application_1/data/transaction_repository.dart';
import 'package:flutter_application_1/models/app_settings.dart';
import 'package:flutter_application_1/models/monthly_summary.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/state/expense_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 18, 10, 30);
  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);

  Future<ExpenseController> loadedController(
    FakeTransactionRepository repository,
  ) async {
    final controller = ExpenseController(repository, clock: () => fixedNow);
    await controller.load();
    return controller;
  }

  group('loading', () {
    test('loads transactions and settings from the repository', () async {
      final expense = makeTransaction(id: 'e1', amountCentavos: 25050);
      final repository = FakeTransactionRepository(
        transactions: [expense],
        settings: const AppSettings(monthlyBudgetCentavos: 500000),
      );
      final controller = await loadedController(repository);

      expect(controller.transactions, [expense]);
      expect(controller.monthlyBudgetCentavos, 500000);
      expect(controller.hasAnyData, isTrue);
      expect(controller.loadError, isNull);
      expect(controller.isLoading, isFalse);
      expect(controller.today, DateTime(2026, 12, 18));
      addTearDown(controller.dispose);
    });

    test('records a load failure and can retry later', () async {
      final expense = makeTransaction(id: 'e1');
      final repository = FakeTransactionRepository(transactions: [expense])
        ..failNextLoad = true;
      final controller = ExpenseController(repository, clock: () => fixedNow);

      await controller.load();
      expect(controller.loadError, isNotNull);
      expect(controller.transactions, isEmpty);
      expect(controller.isLoading, isFalse);

      await controller.load();
      expect(controller.loadError, isNull);
      expect(controller.transactions, [expense]);
      addTearDown(controller.dispose);
    });
  });

  group('mutations', () {
    test('addTransaction saves before exposing the new record', () async {
      final repository = FakeTransactionRepository();
      final controller = await loadedController(repository);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications += 1);

      final expense = makeTransaction(id: 'e1', amountCentavos: 25050);
      await controller.addTransaction(expense);

      expect(controller.transactions, [expense]);
      expect(repository.snapshot.transactions, [expense]);
      expect(repository.saveCount, 1);
      expect(notifications, 1);
    });

    test('updateTransaction replaces the matching record', () async {
      final original = makeTransaction(
        id: 'e1',
        amountCentavos: 10000,
        note: 'Old',
      );
      final repository = FakeTransactionRepository(transactions: [original]);
      final controller = await loadedController(repository);
      addTearDown(controller.dispose);

      final updated = makeTransaction(
        id: 'e1',
        amountCentavos: 15000,
        note: 'New',
      );
      await controller.updateTransaction(updated);

      expect(controller.transactions, [updated]);
      expect(repository.snapshot.transactions, [updated]);
      expect(repository.saveCount, 1);

      await expectLater(
        controller.updateTransaction(makeTransaction(id: 'missing')),
        throwsStateError,
      );
      expect(controller.transactions, [updated]);
      expect(repository.saveCount, 1);
    });

    test(
      'deleteTransaction removes a record and ignores unknown ids',
      () async {
        final first = makeTransaction(id: 'e1');
        final second = makeTransaction(id: 'e2');
        final repository = FakeTransactionRepository(
          transactions: [first, second],
        );
        final controller = await loadedController(repository);
        addTearDown(controller.dispose);

        await controller.deleteTransaction('e1');
        expect(controller.transactions, [second]);
        expect(repository.snapshot.transactions, [second]);
        expect(repository.saveCount, 1);

        await controller.deleteTransaction('missing');
        expect(controller.transactions, [second]);
        expect(repository.saveCount, 1);

        await controller.addTransaction(first);
        expect(controller.transactions, containsAll([first, second]));
        expect(repository.saveCount, 2);
      },
    );

    test(
      'a failed save leaves state unchanged and the queue keeps working',
      () async {
        final repository = FakeTransactionRepository();
        final controller = await loadedController(repository);
        addTearDown(controller.dispose);
        final first = makeTransaction(id: 'e1');
        final second = makeTransaction(id: 'e2');

        repository.failNextSave = true;
        await expectLater(
          controller.addTransaction(first),
          throwsA(isA<LedgerStorageException>()),
        );
        expect(controller.transactions, isEmpty);
        expect(repository.snapshot.transactions, isEmpty);

        await controller.addTransaction(second);
        expect(controller.transactions, [second]);
        expect(repository.snapshot.transactions, [second]);
      },
    );

    test('serializes rapid mutations so no transaction is lost', () async {
      final repository = FakeTransactionRepository(
        saveDelay: const Duration(milliseconds: 5),
      );
      final controller = await loadedController(repository);
      addTearDown(controller.dispose);

      final first = makeTransaction(id: 'e1');
      final second = makeTransaction(id: 'e2');
      final third = makeTransaction(id: 'e3');

      await Future.wait([
        controller.addTransaction(first),
        controller.addTransaction(second),
        controller.addTransaction(third),
      ]);

      expect(controller.transactions, [first, second, third]);
      expect(repository.snapshot.transactions, [first, second, third]);
      expect(repository.saveCount, 3);
    });

    test(
      'setMonthlyBudget validates, saves, and can remove the budget',
      () async {
        final repository = FakeTransactionRepository();
        final controller = await loadedController(repository);
        addTearDown(controller.dispose);

        await expectLater(controller.setMonthlyBudget(0), throwsArgumentError);
        await expectLater(
          controller.setMonthlyBudget(-100),
          throwsArgumentError,
        );
        expect(repository.saveCount, 0);

        await controller.setMonthlyBudget(500000);
        expect(controller.monthlyBudgetCentavos, 500000);
        expect(repository.snapshot.settings.monthlyBudgetCentavos, 500000);

        await controller.setMonthlyBudget(500000);
        expect(repository.saveCount, 1);

        await controller.setMonthlyBudget(null);
        expect(controller.monthlyBudgetCentavos, isNull);
        expect(repository.snapshot.settings.monthlyBudgetCentavos, isNull);
        expect(repository.saveCount, 2);
        expect(controller.hasAnyData, isFalse);
      },
    );

    test('clearAllData removes transactions and budget in one save', () async {
      final repository = FakeTransactionRepository(
        transactions: [makeTransaction(id: 'e1')],
        settings: const AppSettings(monthlyBudgetCentavos: 500000),
      );
      final controller = await loadedController(repository);
      addTearDown(controller.dispose);

      await controller.clearAllData();

      expect(controller.transactions, isEmpty);
      expect(controller.monthlyBudgetCentavos, isNull);
      expect(controller.hasAnyData, isFalse);
      expect(repository.snapshot.transactions, isEmpty);
      expect(repository.snapshot.settings.monthlyBudgetCentavos, isNull);
      expect(repository.saveCount, 1);

      await controller.clearAllData();
      expect(repository.saveCount, 1);
    });
  });

  group('monthly queries', () {
    late FakeTransactionRepository repository;
    late ExpenseController controller;

    setUp(() async {
      repository = FakeTransactionRepository(
        transactions: [
          makeTransaction(
            id: 'dec-food-1',
            amountCentavos: 10000,
            categoryId: 'expense_food',
            date: DateTime(2026, 12, 18),
            createdAt: DateTime(2026, 12, 18, 9),
          ),
          makeTransaction(
            id: 'dec-food-2',
            amountCentavos: 5000,
            categoryId: 'expense_food',
            date: DateTime(2026, 12, 5),
            createdAt: DateTime(2026, 12, 5, 12),
          ),
          makeTransaction(
            id: 'dec-transport',
            amountCentavos: 30000,
            categoryId: 'expense_transport',
            date: DateTime(2026, 12, 18),
            createdAt: DateTime(2026, 12, 18, 10),
          ),
          makeTransaction(
            id: 'dec-unknown',
            amountCentavos: 5000,
            categoryId: 'expense_removed_category',
            date: DateTime(2026, 12, 10),
            createdAt: DateTime(2026, 12, 10, 8),
          ),
          makeTransaction(
            id: 'dec-salary',
            type: TransactionType.income,
            amountCentavos: 500000,
            categoryId: 'income_salary',
            date: DateTime(2026, 12, 15),
            createdAt: DateTime(2026, 12, 15, 8),
          ),
          makeTransaction(
            id: 'nov-food',
            amountCentavos: 70000,
            categoryId: 'expense_food',
            date: DateTime(2026, 11, 20),
            createdAt: DateTime(2026, 11, 20, 9),
          ),
        ],
      );
      controller = await loadedController(repository);
    });

    tearDown(() => controller.dispose());

    test('transactionsForMonth filters and sorts newest first', () {
      final decemberTransactions = controller.transactionsForMonth(december);

      expect(decemberTransactions.map((item) => item.id).toList(), [
        'dec-transport',
        'dec-food-1',
        'dec-salary',
        'dec-unknown',
        'dec-food-2',
      ]);
      expect(controller.transactionsForMonth(november).map((item) => item.id), [
        'nov-food',
      ]);
      expect(controller.transactionsForMonth(DateTime(2027, 1)), isEmpty);
    });

    test(
      'summaryForMonth separates income and expenses and ignores other months',
      () {
        final summary = controller.summaryForMonth(december);

        expect(summary.incomeCentavos, 500000);
        expect(summary.expenseCentavos, 50000);
        expect(summary.balanceCentavos, 450000);

        final novemberSummary = controller.summaryForMonth(november);
        expect(novemberSummary.incomeCentavos, 0);
        expect(novemberSummary.expenseCentavos, 70000);
        expect(novemberSummary.balanceCentavos, -70000);
      },
    );

    test(
      'dailyActivityForMonth groups counts, expenses, and income by day',
      () {
        final decemberActivity = controller.dailyActivityForMonth(december);

        expect(decemberActivity, {
          DateTime(2026, 12, 18): const DayActivity(
            transactionCount: 2,
            expenseCentavos: 40000,
            incomeCentavos: 0,
          ),
          DateTime(2026, 12, 15): const DayActivity(
            transactionCount: 1,
            expenseCentavos: 0,
            incomeCentavos: 500000,
          ),
          DateTime(2026, 12, 10): const DayActivity(
            transactionCount: 1,
            expenseCentavos: 5000,
            incomeCentavos: 0,
          ),
          DateTime(2026, 12, 5): const DayActivity(
            transactionCount: 1,
            expenseCentavos: 5000,
            incomeCentavos: 0,
          ),
        });
        expect(decemberActivity[DateTime(2026, 12, 18)]!.hasActivity, isTrue);

        expect(controller.dailyActivityForMonth(november), {
          DateTime(2026, 11, 20): const DayActivity(
            transactionCount: 1,
            expenseCentavos: 70000,
            incomeCentavos: 0,
          ),
        });
        expect(controller.dailyActivityForMonth(DateTime(2027, 1)), isEmpty);
      },
    );

    test(
      'dailyActivityForMonth combines expenses and income on the same day',
      () async {
        await controller.addTransaction(
          makeTransaction(
            id: 'dec-extra-income',
            type: TransactionType.income,
            amountCentavos: 25000,
            categoryId: 'income_freelance',
            date: DateTime(2026, 12, 18, 22),
            createdAt: DateTime(2026, 12, 18, 22),
          ),
        );

        expect(
          controller.dailyActivityForMonth(december)[DateTime(2026, 12, 18)],
          const DayActivity(
            transactionCount: 3,
            expenseCentavos: 40000,
            incomeCentavos: 25000,
          ),
        );
      },
    );

    test(
      'expensesByCategoryForMonth aggregates, sorts, and calculates shares',
      () {
        final breakdown = controller.expensesByCategoryForMonth(december);

        expect(breakdown.map((item) => item.category.label).toList(), [
          'Transport',
          'Food & Dining',
          'Other',
        ]);
        expect(breakdown[0].amountCentavos, 30000);
        expect(breakdown[1].amountCentavos, 15000);
        expect(breakdown[2].amountCentavos, 5000);
        expect(
          breakdown.map((item) => item.share).reduce((a, b) => a + b),
          closeTo(1.0, 0.0001),
        );
        expect(breakdown[0].share, closeTo(0.6, 0.0001));
        expect(
          controller.expensesByCategoryForMonth(DateTime(2027, 1)),
          isEmpty,
        );
      },
    );

    test(
      'budgetStatusForMonth is null without a budget and tracks expenses only',
      () async {
        expect(controller.budgetStatusForMonth(december), isNull);

        await controller.setMonthlyBudget(100000);
        final under = controller.budgetStatusForMonth(december)!;
        expect(under.budgetCentavos, 100000);
        expect(under.spentCentavos, 50000);
        expect(under.remainingCentavos, 50000);
        expect(under.progress, closeTo(0.5, 0.0001));
        expect(under.isOverBudget, isFalse);

        await controller.addTransaction(
          makeTransaction(
            id: 'dec-big',
            amountCentavos: 75000,
            categoryId: 'expense_shopping',
            date: DateTime(2026, 12, 18),
            createdAt: DateTime(2026, 12, 18, 11),
          ),
        );
        final over = controller.budgetStatusForMonth(december)!;
        expect(over.spentCentavos, 125000);
        expect(over.remainingCentavos, -25000);
        expect(over.isOverBudget, isTrue);
        expect(over.progress, 1.0);

        // Income and other months do not change December's budget status.
        final novemberStatus = controller.budgetStatusForMonth(november)!;
        expect(novemberStatus.spentCentavos, 70000);
        expect(novemberStatus.remainingCentavos, 30000);
      },
    );
  });
}
