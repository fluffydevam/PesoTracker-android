import 'dart:convert';

import 'package:flutter_application_1/data/transaction_repository.dart';
import 'package:flutter_application_1/models/app_settings.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/models/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storageKey = SharedPreferencesTransactionRepository.storageKey;

  Future<SharedPreferencesTransactionRepository> repositoryWith(
    Map<String, Object> values,
  ) async {
    SharedPreferences.setMockInitialValues(values);
    final preferences = await SharedPreferences.getInstance();
    return SharedPreferencesTransactionRepository(preferences);
  }

  group('SharedPreferencesTransactionRepository', () {
    test('returns an empty ledger when nothing is stored', () async {
      final repository = await repositoryWith({});
      final snapshot = await repository.load();

      expect(snapshot.transactions, isEmpty);
      expect(snapshot.settings, const AppSettings());
    });

    test(
      'saves and loads transactions and settings as versioned JSON',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final repository = SharedPreferencesTransactionRepository(preferences);

        final expense = TransactionRecord(
          id: 'expense-1',
          type: TransactionType.expense,
          amountCentavos: 25050,
          categoryId: 'expense_food',
          date: DateTime(2026, 12, 18),
          createdAt: DateTime(2026, 12, 18, 10, 30),
          note: 'Lunch',
        );
        final income = TransactionRecord(
          id: 'income-1',
          type: TransactionType.income,
          amountCentavos: 500000,
          categoryId: 'income_salary',
          date: DateTime(2026, 12, 15),
          createdAt: DateTime(2026, 12, 15, 8),
        );

        await repository.save(
          LedgerSnapshot(
            transactions: [expense, income],
            settings: const AppSettings(monthlyBudgetCentavos: 500000),
          ),
        );

        final raw = preferences.getString(storageKey);
        expect(raw, isNotNull);
        final decoded = jsonDecode(raw!) as Map<String, dynamic>;
        expect(decoded['version'], 1);
        expect(decoded['transactions'], hasLength(2));

        final loaded = await repository.load();
        expect(loaded.transactions, [expense, income]);
        expect(loaded.settings.monthlyBudgetCentavos, 500000);
      },
    );

    test('skips malformed entries but keeps valid ones and settings', () async {
      final valid = TransactionRecord(
        id: 'valid-1',
        type: TransactionType.expense,
        amountCentavos: 5000,
        categoryId: 'expense_transport',
        date: DateTime(2026, 12, 18),
        createdAt: DateTime(2026, 12, 18, 9),
      ).toJson();
      final validAgain = TransactionRecord(
        id: 'valid-2',
        type: TransactionType.income,
        amountCentavos: 100000,
        categoryId: 'income_salary',
        date: DateTime(2026, 12, 17),
        createdAt: DateTime(2026, 12, 17, 9),
      ).toJson();

      final repository = await repositoryWith({
        storageKey: jsonEncode({
          'version': 1,
          'transactions': [
            valid,
            {'id': 'broken'},
            'not-a-map',
            {...validAgain, 'amountCentavos': -5},
            validAgain,
          ],
          'settings': {'monthlyBudgetCentavos': 500000},
        }),
      });

      final snapshot = await repository.load();
      expect(snapshot.transactions.map((item) => item.id), [
        'valid-1',
        'valid-2',
      ]);
      expect(snapshot.settings.monthlyBudgetCentavos, 500000);
    });

    test(
      'falls back safely when stored JSON is corrupt or the wrong shape',
      () async {
        for (final raw in ['not json at all', '[]', '42', '"hello"']) {
          final repository = await repositoryWith({storageKey: raw});
          final snapshot = await repository.load();
          expect(snapshot.transactions, isEmpty, reason: 'raw value: $raw');
          expect(snapshot.settings, const AppSettings());
        }
      },
    );

    test(
      'falls back to default settings when the stored settings are invalid',
      () async {
        final transaction = TransactionRecord(
          id: 'valid-1',
          type: TransactionType.expense,
          amountCentavos: 5000,
          categoryId: 'expense_transport',
          date: DateTime(2026, 12, 18),
          createdAt: DateTime(2026, 12, 18, 9),
        ).toJson();

        final repository = await repositoryWith({
          storageKey: jsonEncode({
            'version': 1,
            'transactions': [transaction],
            'settings': {'monthlyBudgetCentavos': 'invalid'},
          }),
        });

        final snapshot = await repository.load();
        expect(snapshot.transactions, hasLength(1));
        expect(snapshot.settings, const AppSettings());
      },
    );

    test('ignores non-list transaction data and missing settings', () async {
      final repository = await repositoryWith({
        storageKey: jsonEncode({
          'version': 1,
          'transactions': {'not': 'a list'},
        }),
      });

      final snapshot = await repository.load();
      expect(snapshot.transactions, isEmpty);
      expect(snapshot.settings, const AppSettings());
    });
  });
}
