import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/date_helpers.dart';
import '../core/money.dart';
import '../models/monthly_summary.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import '../state/expense_controller.dart';
import '../state/expense_scope.dart';
import '../widgets/delete_feedback.dart';
import '../widgets/empty_state.dart';
import '../widgets/month_selector.dart';
import '../widgets/page_header.dart';
import '../widgets/transaction_calendar.dart';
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
  DateTime? _selectedDay;

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameMonth(oldWidget.selectedMonth, widget.selectedMonth)) {
      _selectedDay = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectDay(DateTime day) {
    FocusScope.of(context).unfocus();
    final current = _selectedDay;
    setState(() {
      _selectedDay = current != null && isSameDay(current, day)
          ? null
          : dateOnly(day);
    });
  }

  void _clearSelectedDay() {
    setState(() => _selectedDay = null);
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
    final remainingForMonth = allForMonth
        .where((transaction) => !_removingIds.contains(transaction.id))
        .toList();
    final activityByDay = controller.dailyActivityForMonth(
      widget.selectedMonth,
    );
    final selectedDay = _selectedDay;
    final dayActivity = selectedDay == null ? null : activityByDay[selectedDay];
    final dayTransactions = selectedDay == null
        ? remainingForMonth
        : remainingForMonth
              .where((transaction) => isSameDay(transaction.date, selectedDay))
              .toList();
    final visible = _applyFilters(dayTransactions);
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
              const SizedBox(height: 12),
              TransactionCalendar(
                month: widget.selectedMonth,
                today: controller.today,
                selectedDay: selectedDay,
                activityByDay: activityByDay,
                onDaySelected: _selectDay,
              ),
              if (selectedDay != null) ...[
                const SizedBox(height: 12),
                _buildSelectedDaySummary(
                  context,
                  day: selectedDay,
                  activity: dayActivity,
                ),
              ],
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
              if (selectedDay != null && dayTransactions.isEmpty)
                EmptyState(
                  key: const Key('empty-day-state'),
                  icon: Icons.event_note_rounded,
                  title: 'No transactions on ${formatMonthDay(selectedDay)}',
                  message: 'Nothing was recorded for this day.',
                  actionLabel: 'Add for this day',
                  onAction: () =>
                      openTransactionForm(context, initialDate: selectedDay),
                )
              else if (remainingForMonth.isEmpty)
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
                  if (selectedDay == null)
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
                    )
                  else
                    const SizedBox(height: 6),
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

  Widget _buildSelectedDaySummary(
    BuildContext context, {
    required DateTime day,
    required DayActivity? activity,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = activity?.transactionCount ?? 0;
    final expense = activity?.expenseCentavos ?? 0;
    final income = activity?.incomeCentavos ?? 0;
    final details = <String>[
      '$count ${count == 1 ? 'entry' : 'entries'}',
      if (expense > 0) '${formatPesos(expense)} spent',
      if (income > 0) '${formatPesos(income)} received',
    ].join(' · ');

    return Card(
      key: const Key('selected-day-summary'),
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatWeekdayDate(day),
                    key: const Key('selected-day-title'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('show-all-days-button'),
                  onPressed: _clearSelectedDay,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onPrimaryContainer,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Show all days'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                details,
                key: const Key('selected-day-details'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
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
