import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/money.dart';
import '../models/monthly_summary.dart';
import '../state/expense_scope.dart';
import 'budget_dialog.dart';

/// Shows either a prompt to set a budget or progress toward the monthly limit.
class BudgetCard extends StatelessWidget {
  const BudgetCard({super.key, required this.status});

  /// `null` when no monthly budget has been set.
  final BudgetStatus? status;

  @override
  Widget build(BuildContext context) {
    final controller = ExpenseScope.read(context);
    final status = this.status;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: status == null
            ? _UnsetBudget(
                onSetBudget: () => showBudgetDialog(context, controller),
              )
            : _SetBudget(
                status: status,
                onEdit: () => showBudgetDialog(context, controller),
              ),
      ),
    );
  }
}

class _UnsetBudget extends StatelessWidget {
  const _UnsetBudget({required this.onSetBudget});

  final VoidCallback onSetBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _BudgetIcon(
              icon: Icons.savings_rounded,
              background: scheme.primaryContainer,
              foreground: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monthly budget', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'No budget set yet',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Set a monthly spending limit and track how much you have left.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: onSetBudget,
          icon: const Icon(Icons.tune_rounded, size: 18),
          label: const Text('Set budget'),
        ),
      ],
    );
  }
}

class _SetBudget extends StatelessWidget {
  const _SetBudget({required this.status, required this.onEdit});

  final BudgetStatus status;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final finance = FinanceColors.of(context);

    final isOver = status.isOverBudget;
    final isWarning = !isOver && status.ratio >= 0.8;
    final progressColor = isOver
        ? finance.expense
        : isWarning
        ? finance.warning
        : scheme.primary;
    final percentUsed = (status.ratio * 100).round();
    final progressPercent = (status.progress * 100).round();
    final statusColor = isOver ? finance.expense : scheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _BudgetIcon(
              icon: Icons.savings_rounded,
              background: scheme.primaryContainer,
              foreground: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monthly budget', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Spent ${formatPesos(status.spentCentavos)} of '
                    '${formatPesos(status.budgetCentavos)}',
                    key: const Key('budget-spent-of'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit budget',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: status.progress,
            minHeight: 10,
            color: progressColor,
            backgroundColor: scheme.surfaceContainerHighest,
            semanticsLabel: 'Budget used',
            semanticsValue: '$progressPercent%',
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                isOver
                    ? 'Over budget by '
                          '${formatPesos(-status.remainingCentavos)}'
                    : '${formatPesos(status.remainingCentavos)} left',
                key: const Key('budget-remaining'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percentUsed% used',
              key: const Key('budget-percent'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isOver ? finance.expense : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BudgetIcon extends StatelessWidget {
  const _BudgetIcon({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, size: 22, color: foreground),
    );
  }
}
