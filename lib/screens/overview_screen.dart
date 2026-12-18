import 'package:material_ui/material_ui.dart';

import '../core/date_helpers.dart';
import '../state/expense_scope.dart';
import '../widgets/budget_card.dart';
import '../widgets/category_breakdown.dart';
import '../widgets/empty_state.dart';
import '../widgets/month_selector.dart';
import '../widgets/page_header.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_form_screen.dart';

/// The home tab: balance, budget, category breakdown, and recent activity for
/// the selected month.
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSeeAll,
    required this.onAddTransaction,
  });

  final DateTime selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback? onNextMonth;
  final VoidCallback onSeeAll;
  final VoidCallback onAddTransaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = ExpenseScope.of(context);

    final summary = controller.summaryForMonth(selectedMonth);
    final budgetStatus = controller.budgetStatusForMonth(selectedMonth);
    final breakdown = controller.expensesByCategoryForMonth(selectedMonth);
    final monthTransactions = controller.transactionsForMonth(selectedMonth);
    final recent = monthTransactions.take(5).toList();
    final loadError = controller.loadError;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'Overview'),
              const SizedBox(height: 14),
              MonthSelector(
                month: selectedMonth,
                onPrevious: onPreviousMonth,
                onNext: onNextMonth,
              ),
              const SizedBox(height: 16),
              if (loadError != null) ...[
                _LoadErrorBanner(message: loadError),
                const SizedBox(height: 16),
              ],
              SummaryCard(summary: summary),
              const SizedBox(height: 16),
              BudgetCard(status: budgetStatus),
              const SizedBox(height: 24),
              if (monthTransactions.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions this month',
                  message:
                      'Add your first expense or income for '
                      '${formatMonthYear(selectedMonth)} to see your summary '
                      'here.',
                  actionLabel: 'Add transaction',
                  onAction: onAddTransaction,
                )
              else ...[
                _SectionHeader(
                  title: 'Spending by category',
                  subtitle: summary.expenseCentavos > 0
                      ? 'Where your money went this month'
                      : null,
                ),
                const SizedBox(height: 10),
                CategoryBreakdown(items: breakdown),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recent transactions',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: onSeeAll,
                      child: const Text('See all'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Card(
                  child: Column(
                    children: [
                      for (var index = 0; index < recent.length; index++) ...[
                        if (index > 0) const Divider(indent: 72),
                        TransactionTile(
                          key: ValueKey('transaction-tile-${recent[index].id}'),
                          transaction: recent[index],
                          showDate: true,
                          today: controller.today,
                          onTap: () => openTransactionForm(
                            context,
                            transaction: recent[index],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _LoadErrorBanner extends StatelessWidget {
  const _LoadErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
