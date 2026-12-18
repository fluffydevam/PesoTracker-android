import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/date_helpers.dart';
import '../core/money.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';

/// A single row showing a transaction's category, optional note/date, amount,
/// and sign.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = false,
    this.today,
  });

  final TransactionRecord transaction;
  final VoidCallback? onTap;

  /// Adds the transaction's date before its note (used on the Overview tab).
  final bool showDate;

  /// Reference "today" for short dates; defaults to the real current date.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final finance = FinanceColors.of(context);

    final category = categoryFor(transaction.type, transaction.categoryId);
    final displayColor = categoryDisplayColor(context, category.color);
    final isExpense = transaction.type == TransactionType.expense;
    final amountColor = isExpense ? finance.expense : finance.income;
    final amountText =
        '${isExpense ? '-' : '+'}${formatPesos(transaction.amountCentavos)}';

    final subtitleParts = <String>[
      if (showDate)
        formatShortDate(transaction.date, today: today ?? DateTime.now()),
      if (transaction.note.isNotEmpty) transaction.note,
    ];
    final subtitle = subtitleParts.join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: displayColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, size: 22, color: displayColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category.label,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 148),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Semantics(
                  label:
                      '${isExpense ? 'Expense' : 'Income'} of '
                      '${formatPesos(transaction.amountCentavos)}',
                  child: ExcludeSemantics(
                    child: Text(
                      amountText,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: amountColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
