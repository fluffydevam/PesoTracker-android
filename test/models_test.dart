import 'dart:convert';

import 'package:flutter_application_1/models/app_settings.dart';
import 'package:flutter_application_1/models/monthly_summary.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/models/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TransactionRecord', () {
    final record = TransactionRecord(
      id: 'abc-123',
      type: TransactionType.expense,
      amountCentavos: 25050,
      categoryId: 'expense_food',
      date: DateTime(2026, 12, 18),
      createdAt: DateTime(2026, 12, 18, 10, 30, 15),
      note: 'Lunch with team',
    );

    test('round-trips through JSON', () {
      final encoded = jsonEncode(record.toJson());
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;

      expect(TransactionRecord.fromJson(decoded), record);
    });

    test(
      'supports income transactions and defaults a missing note to empty',
      () {
        final income = TransactionRecord(
          id: 'income-1',
          type: TransactionType.income,
          amountCentavos: 500000,
          categoryId: 'income_salary',
          date: DateTime(2026, 12, 15),
          createdAt: DateTime(2026, 12, 15, 8),
        );
        final json = income.toJson()..remove('note');

        expect(TransactionRecord.fromJson(json), income);
      },
    );

    test('rejects malformed JSON', () {
      final valid = record.toJson();

      expect(
        () => TransactionRecord.fromJson({...valid, 'id': ''}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'id': 5}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'type': 'transfer'}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'amountCentavos': 0}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'amountCentavos': '100'}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'categoryId': ''}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'date': 'not-a-date'}),
        throwsFormatException,
      );
      expect(
        () => TransactionRecord.fromJson({...valid, 'createdAt': null}),
        throwsFormatException,
      );
    });

    test('generateId returns distinct non-empty ids', () {
      final now = DateTime(2026, 12, 18, 10);
      final first = TransactionRecord.generateId(now);
      final second = TransactionRecord.generateId(now);

      expect(first, isNotEmpty);
      expect(second, isNotEmpty);
      expect(first, isNot(second));
    });
  });

  group('AppSettings', () {
    test('round-trips with and without a budget', () {
      const withBudget = AppSettings(monthlyBudgetCentavos: 500000);
      const withoutBudget = AppSettings();

      expect(AppSettings.fromJson(withBudget.toJson()), withBudget);
      expect(AppSettings.fromJson(withoutBudget.toJson()), withoutBudget);
    });

    test('rejects invalid budgets', () {
      expect(
        () => AppSettings.fromJson({'monthlyBudgetCentavos': 0}),
        throwsFormatException,
      );
      expect(
        () => AppSettings.fromJson({'monthlyBudgetCentavos': -100}),
        throwsFormatException,
      );
      expect(
        () => AppSettings.fromJson({'monthlyBudgetCentavos': '500'}),
        throwsFormatException,
      );
    });
  });

  group('categories', () {
    test('preset ids are unique and match their transaction type', () {
      final ids = allCategories.map((category) => category.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(expenseCategories, isNotEmpty);
      expect(incomeCategories, isNotEmpty);
      expect(
        expenseCategories.every((c) => c.type == TransactionType.expense),
        isTrue,
      );
      expect(
        incomeCategories.every((c) => c.type == TransactionType.income),
        isTrue,
      );
    });

    test('categoryFor resolves presets and falls back to Other', () {
      expect(
        categoryFor(TransactionType.expense, 'expense_food').label,
        'Food & Dining',
      );
      expect(
        categoryFor(TransactionType.income, 'income_salary').label,
        'Salary',
      );
      expect(
        categoryFor(TransactionType.expense, 'missing').id,
        'expense_other',
      );
      expect(
        categoryFor(TransactionType.income, 'expense_food').id,
        'income_other',
      );
    });

    test('isPresetCategory checks both id and type', () {
      expect(isPresetCategory(TransactionType.expense, 'expense_food'), isTrue);
      expect(isPresetCategory(TransactionType.income, 'expense_food'), isFalse);
      expect(isPresetCategory(TransactionType.expense, 'missing'), isFalse);
      expect(categoriesFor(TransactionType.income), incomeCategories);
    });
  });

  group('BudgetStatus', () {
    test('reports remaining amounts and clamped progress', () {
      const under = BudgetStatus(budgetCentavos: 100000, spentCentavos: 40000);
      const exact = BudgetStatus(budgetCentavos: 100000, spentCentavos: 100000);
      const over = BudgetStatus(budgetCentavos: 100000, spentCentavos: 125000);

      expect(under.remainingCentavos, 60000);
      expect(under.isOverBudget, isFalse);
      expect(under.ratio, closeTo(0.4, 0.0001));
      expect(under.progress, closeTo(0.4, 0.0001));

      expect(exact.remainingCentavos, 0);
      expect(exact.isAtLimit, isTrue);
      expect(exact.isOverBudget, isFalse);
      expect(exact.progress, 1.0);

      expect(over.remainingCentavos, -25000);
      expect(over.isOverBudget, isTrue);
      expect(over.ratio, closeTo(1.25, 0.0001));
      expect(over.progress, 1.0);
    });
  });
}
