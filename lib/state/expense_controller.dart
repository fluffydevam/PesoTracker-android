import 'package:flutter/foundation.dart';

import '../core/date_helpers.dart';
import '../data/transaction_repository.dart';
import '../models/app_settings.dart';
import '../models/monthly_summary.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';

/// Holds the ledger in memory, saves every change, and exposes monthly totals.
///
/// Changes are written to storage *before* they are applied in memory. If a
/// save fails, the in-memory state stays untouched and the error is rethrown so
/// the screen can tell the user. Mutations run one at a time in a queue, which
/// prevents rapid actions (for example two quick deletes) from overwriting
/// each other.
class ExpenseController extends ChangeNotifier {
  ExpenseController(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;
  final DateTime Function() _clock;

  List<TransactionRecord> _transactions = const [];
  AppSettings _settings = const AppSettings();
  bool _isLoading = false;
  String? _loadError;
  Future<void> _queue = Future<void>.value();

  List<TransactionRecord> get transactions => _transactions;

  AppSettings get settings => _settings;

  int? get monthlyBudgetCentavos => _settings.monthlyBudgetCentavos;

  bool get isLoading => _isLoading;

  /// Message for the most recent failed load, or `null` if loading worked.
  String? get loadError => _loadError;

  bool get hasAnyData =>
      _transactions.isNotEmpty || _settings.monthlyBudgetCentavos != null;

  /// Current date and time, according to the controller's clock.
  DateTime get now => _clock();

  /// Today's date without the time of day.
  DateTime get today => dateOnly(_clock());

  /// Loads saved transactions and settings.
  ///
  /// A failure is stored in [loadError] instead of being thrown, so the app can
  /// still open and explain what happened.
  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final snapshot = await _repository.load();
      _transactions = List.unmodifiable(snapshot.transactions);
      _settings = snapshot.settings;
    } catch (_) {
      _loadError = "We couldn't load your saved data.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionRecord record) {
    return _enqueue(() async {
      final next = [..._transactions, record];
      await _commit(transactions: next);
    });
  }

  Future<void> updateTransaction(TransactionRecord record) {
    return _enqueue(() async {
      final index = _transactions.indexWhere((item) => item.id == record.id);
      if (index == -1) {
        throw StateError('Transaction not found: ${record.id}');
      }
      final next = [..._transactions];
      next[index] = record;
      await _commit(transactions: next);
    });
  }

  Future<void> deleteTransaction(String id) {
    return _enqueue(() async {
      final next = _transactions.where((item) => item.id != id).toList();
      if (next.length == _transactions.length) return;
      await _commit(transactions: next);
    });
  }

  /// Sets the recurring monthly budget, or removes it when [budgetCentavos] is
  /// `null`.
  Future<void> setMonthlyBudget(int? budgetCentavos) {
    return _enqueue(() async {
      if (budgetCentavos != null && budgetCentavos <= 0) {
        throw ArgumentError.value(
          budgetCentavos,
          'budgetCentavos',
          'must be greater than zero',
        );
      }
      if (budgetCentavos == _settings.monthlyBudgetCentavos) return;
      await _commit(
        settings: AppSettings(monthlyBudgetCentavos: budgetCentavos),
      );
    });
  }

  /// Deletes every transaction and removes the monthly budget.
  Future<void> clearAllData() {
    return _enqueue(() async {
      if (_transactions.isEmpty && _settings.monthlyBudgetCentavos == null) {
        return;
      }
      await _commit(transactions: const [], settings: const AppSettings());
    });
  }

  /// Transactions in [month], newest first.
  List<TransactionRecord> transactionsForMonth(DateTime month) {
    final filtered = _transactions
        .where((item) => isSameMonth(item.date, month))
        .toList();

    filtered.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final byCreatedAt = b.createdAt.compareTo(a.createdAt);
      if (byCreatedAt != 0) return byCreatedAt;
      return b.id.compareTo(a.id);
    });

    return List.unmodifiable(filtered);
  }

  /// Per-day totals for every day in [month] that has at least one
  /// transaction.
  ///
  /// Keys are date-only values (the time of day is stripped).
  Map<DateTime, DayActivity> dailyActivityForMonth(DateTime month) {
    final countByDay = <DateTime, int>{};
    final expenseByDay = <DateTime, int>{};
    final incomeByDay = <DateTime, int>{};

    for (final item in _transactions) {
      if (!isSameMonth(item.date, month)) continue;
      final day = dateOnly(item.date);
      countByDay.update(day, (value) => value + 1, ifAbsent: () => 1);
      if (item.type == TransactionType.income) {
        incomeByDay.update(
          day,
          (value) => value + item.amountCentavos,
          ifAbsent: () => item.amountCentavos,
        );
      } else {
        expenseByDay.update(
          day,
          (value) => value + item.amountCentavos,
          ifAbsent: () => item.amountCentavos,
        );
      }
    }

    return Map.unmodifiable({
      for (final entry in countByDay.entries)
        entry.key: DayActivity(
          transactionCount: entry.value,
          expenseCentavos: expenseByDay[entry.key] ?? 0,
          incomeCentavos: incomeByDay[entry.key] ?? 0,
        ),
    });
  }

  /// Income, expenses, and balance for [month].
  MonthlySummary summaryForMonth(DateTime month) {
    var income = 0;
    var expenses = 0;

    for (final item in _transactions) {
      if (!isSameMonth(item.date, month)) continue;
      if (item.type == TransactionType.income) {
        income += item.amountCentavos;
      } else {
        expenses += item.amountCentavos;
      }
    }

    return MonthlySummary(incomeCentavos: income, expenseCentavos: expenses);
  }

  /// Expense totals per category for [month], largest first.
  ///
  /// Income is not included because this powers the spending breakdown.
  List<CategorySpending> expensesByCategoryForMonth(DateTime month) {
    final totalsByCategory = <String, int>{};
    var totalExpenses = 0;

    for (final item in _transactions) {
      if (item.type != TransactionType.expense) continue;
      if (!isSameMonth(item.date, month)) continue;

      final category = categoryFor(item.type, item.categoryId);
      totalsByCategory.update(
        category.id,
        (value) => value + item.amountCentavos,
        ifAbsent: () => item.amountCentavos,
      );
      totalExpenses += item.amountCentavos;
    }

    if (totalExpenses == 0) return const [];

    final breakdown = [
      for (final entry in totalsByCategory.entries)
        CategorySpending(
          category: categoryFor(TransactionType.expense, entry.key),
          amountCentavos: entry.value,
          share: entry.value / totalExpenses,
        ),
    ];

    breakdown.sort((a, b) {
      final byAmount = b.amountCentavos.compareTo(a.amountCentavos);
      if (byAmount != 0) return byAmount;
      return a.category.label.compareTo(b.category.label);
    });

    return List.unmodifiable(breakdown);
  }

  /// Budget progress for [month], or `null` when no budget is set.
  ///
  /// Only expenses count toward the budget.
  BudgetStatus? budgetStatusForMonth(DateTime month) {
    final budget = _settings.monthlyBudgetCentavos;
    if (budget == null) return null;

    return BudgetStatus(
      budgetCentavos: budget,
      spentCentavos: summaryForMonth(month).expenseCentavos,
    );
  }

  Future<void> _commit({
    List<TransactionRecord>? transactions,
    AppSettings? settings,
  }) async {
    final nextTransactions = List<TransactionRecord>.unmodifiable(
      transactions ?? _transactions,
    );
    final nextSettings = settings ?? _settings;

    await _repository.save(
      LedgerSnapshot(transactions: nextTransactions, settings: nextSettings),
    );

    _transactions = nextTransactions;
    _settings = nextSettings;
    notifyListeners();
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final result = _queue.then((_) => action());
    // Keep the queue alive after an error; the caller still receives the error.
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
