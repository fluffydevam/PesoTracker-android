import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/date_helpers.dart';
import '../core/money.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import '../state/expense_controller.dart';
import '../state/expense_scope.dart';
import '../widgets/delete_feedback.dart';
import '../widgets/empty_state.dart';
import '../widgets/month_selector.dart';
import '../widgets/page_header.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_form_screen.dart';

enum _TypeFilter { all, expenses, income }

/// The searchable, filterable transaction history for the selected month.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onAddTransaction,
  });

  final DateTime selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback? onNextMonth;
  final VoidCallback onAddTransaction;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _removingIds = <String>{};
  _TypeFilter _filter = _TypeFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {});
  }

  void _clearFilters() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() => _filter = _TypeFilter.all);
  }

  List<TransactionRecord> _applyFilters(List<TransactionRecord> all) {
    final query = _searchController.text.trim().toLowerCase();

    return all.where((transaction) {
      if (_removingIds.contains(transaction.id)) return false;
      if (_filter == _TypeFilter.expenses &&
          transaction.type != TransactionType.expense) {
        return false;
      }
      if (_filter == _TypeFilter.income &&
          transaction.type != TransactionType.income) {
        return false;
      }
      if (query.isEmpty) return true;

      final category = categoryFor(transaction.type, transaction.categoryId);
      return category.label.toLowerCase().contains(query) ||
          transaction.note.toLowerCase().contains(query) ||
          formatPesos(transaction.amountCentavos).toLowerCase().contains(query);
    }).toList();
  }

  Map<DateTime, List<TransactionRecord>> _groupByDay(
    List<TransactionRecord> sorted,
  ) {
    final groups = <DateTime, List<TransactionRecord>>{};
    for (final transaction in sorted) {
      groups.putIfAbsent(dateOnly(transaction.date), () => []).add(transaction);
    }
    return groups;
  }

  Future<void> _deleteRecord(
    ExpenseController controller,
    TransactionRecord record,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await controller.deleteTransaction(record.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _removingIds.remove(record.id));
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't delete the transaction. Please try again."),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _removingIds.remove(record.id));
    showTransactionDeletedSnackBar(
      messenger: messenger,
      controller: controller,
      record: record,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ExpenseScope.of(context);

    final allForMonth = controller.transactionsForMonth(widget.selectedMonth);
    final visible = _applyFilters(allForMonth);
    final groups = _groupByDay(visible);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'Transactions'),
              const SizedBox(height: 14),
              MonthSelector(
                month: widget.selectedMonth,
                onPrevious: widget.onPreviousMonth,
                onNext: widget.onNextMonth,
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('transactions-search-field'),
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search notes or categories',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip(context, _TypeFilter.all, 'All'),
                  _buildFilterChip(context, _TypeFilter.expenses, 'Expenses'),
                  _buildFilterChip(context, _TypeFilter.income, 'Income'),
                ],
              ),
              const SizedBox(height: 18),
              if (allForMonth.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions this month',
                  message:
                      'Add an expense or income for '
                      '${formatMonthYear(widget.selectedMonth)}.',
                  actionLabel: 'Add transaction',
                  onAction: widget.onAddTransaction,
                )
              else if (visible.isEmpty)
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching transactions',
                  message: 'Try a different search or filter.',
                  actionLabel: 'Clear filters',
                  actionIcon: Icons.filter_alt_off_rounded,
                  onAction: _clearFilters,
                )
              else ...[
                Text(
                  '${visible.length} '
                  '${visible.length == 1 ? 'transaction' : 'transactions'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                for (final group in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatDateHeading(
                              group.key,
                              today: controller.today,
                            ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${group.value.length} '
                          '${group.value.length == 1 ? 'entry' : 'entries'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < group.value.length;
                          index++
                        ) ...[
                          if (index > 0) const Divider(indent: 72),
                          _buildDismissibleTile(
                            context,
                            controller,
                            group.value[index],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    _TypeFilter value,
    String label,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = _filter == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: scheme.secondaryContainer,
      backgroundColor: theme.cardTheme.color ?? scheme.surface,
      side: BorderSide(
        color: selected
            ? Colors.transparent
            : scheme.outlineVariant.withValues(alpha: 0.7),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? scheme.onSecondaryContainer : scheme.onSurface,
      ),
    );
  }

  Widget _buildDismissibleTile(
    BuildContext context,
    ExpenseController controller,
    TransactionRecord record,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Dismissible(
      key: ValueKey('transaction-dismiss-${record.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: scheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete',
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.delete_outline_rounded, color: scheme.onErrorContainer),
          ],
        ),
      ),
      onDismissed: (_) {
        // Hide the row immediately; the record itself is removed from the
        // controller only after the save succeeds.
        setState(() => _removingIds.add(record.id));
        unawaited(_deleteRecord(controller, record));
      },
      child: Material(
        color: theme.cardTheme.color ?? scheme.surface,
        child: TransactionTile(
          key: ValueKey('transaction-tile-${record.id}'),
          transaction: record,
          onTap: () => openTransactionForm(context, transaction: record),
        ),
      ),
    );
  }
}
