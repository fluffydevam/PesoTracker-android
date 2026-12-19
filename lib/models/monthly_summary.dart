import 'transaction_category.dart';

/// Income, expenses, and balance for one month.
class MonthlySummary {
  const MonthlySummary({
    required this.incomeCentavos,
    required this.expenseCentavos,
  });

  final int incomeCentavos;
  final int expenseCentavos;

  int get balanceCentavos => incomeCentavos - expenseCentavos;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlySummary &&
        other.incomeCentavos == incomeCentavos &&
        other.expenseCentavos == expenseCentavos;
  }

  @override
  int get hashCode => Object.hash(incomeCentavos, expenseCentavos);
}

/// Activity recorded on one calendar day.
class DayActivity {
  const DayActivity({
    required this.transactionCount,
    required this.expenseCentavos,
    required this.incomeCentavos,
  });

  final int transactionCount;
  final int expenseCentavos;
  final int incomeCentavos;

  bool get hasActivity => transactionCount > 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DayActivity &&
        other.transactionCount == transactionCount &&
        other.expenseCentavos == expenseCentavos &&
        other.incomeCentavos == incomeCentavos;
  }

  @override
  int get hashCode =>
      Object.hash(transactionCount, expenseCentavos, incomeCentavos);
}

/// How much was spent in one category during a month.
class CategorySpending {
  const CategorySpending({
    required this.category,
    required this.amountCentavos,
    required this.share,
  });

  final TransactionCategory category;
  final int amountCentavos;

  /// Fraction of total expenses for the month, between 0 and 1.
  final double share;
}

/// Monthly budget compared with actual expenses.
class BudgetStatus {
  const BudgetStatus({
    required this.budgetCentavos,
    required this.spentCentavos,
  });

  final int budgetCentavos;
  final int spentCentavos;

  /// Amount still available; negative when spending is over budget.
  int get remainingCentavos => budgetCentavos - spentCentavos;

  bool get isOverBudget => spentCentavos > budgetCentavos;

  bool get isAtLimit => spentCentavos == budgetCentavos;

  /// Unclamped fraction of the budget that has been spent (may exceed 1).
  double get ratio => budgetCentavos <= 0 ? 0 : spentCentavos / budgetCentavos;

  /// Fraction for progress indicators, clamped between 0 and 1.
  double get progress => ratio.clamp(0.0, 1.0).toDouble();
}
