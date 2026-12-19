import 'package:material_ui/material_ui.dart';

import '../core/date_helpers.dart';
import '../models/monthly_summary.dart';

/// A month grid that highlights days with recorded transactions.
///
/// Tapping a day (up to today) calls [onDaySelected]; future dates are
/// disabled because the app does not allow future-dated transactions.
class TransactionCalendar extends StatelessWidget {
  const TransactionCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.selectedDay,
    required this.activityByDay,
    required this.onDaySelected,
  });

  /// Any date in the month to display.
  final DateTime month;

  /// Reference "today"; dates after it are shown disabled.
  final DateTime today;

  /// The currently selected day, or `null` when no day is selected.
  final DateTime? selectedDay;

  /// Per-day activity keyed by date-only values.
  final Map<DateTime, DayActivity> activityByDay;

  final ValueChanged<DateTime> onDaySelected;

  static const List<String> _weekdayLabels = [
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];
  static const List<String> _weekdayNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// `yyyy-MM-dd`, used to build stable widget keys.
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final year = month.year;
    final monthNumber = month.month;
    final daysInMonth = DateTime(year, monthNumber + 1, 0).day;
    // Week starts on Sunday: Sunday (7) % 7 == 0 blanks, Monday == 1, etc.
    final leadingBlanks = DateTime(year, monthNumber, 1).weekday % 7;

    final rows = <Widget>[];
    for (var row = 0; row < 6; row++) {
      rows.add(
        Row(
          children: [
            for (var column = 0; column < 7; column++)
              Expanded(
                child: _buildCell(
                  context: context,
                  year: year,
                  monthNumber: monthNumber,
                  daysInMonth: daysInMonth,
                  leadingBlanks: leadingBlanks,
                  row: row,
                  column: column,
                ),
              ),
          ],
        ),
      );
    }

    return Card(
      key: const Key('transactions-calendar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        child: Column(
          children: [
            Row(
              children: [
                for (var index = 0; index < _weekdayLabels.length; index++)
                  Expanded(
                    child: Semantics(
                      label: _weekdayNames[index],
                      child: ExcludeSemantics(
                        child: Center(
                          child: Text(
                            _weekdayLabels[index],
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _buildCell({
    required BuildContext context,
    required int year,
    required int monthNumber,
    required int daysInMonth,
    required int leadingBlanks,
    required int row,
    required int column,
  }) {
    const cellHeight = 44.0;
    final dayNumber = row * 7 + column - leadingBlanks + 1;

    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: cellHeight);
    }

    final date = DateTime(year, monthNumber, dayNumber);
    return SizedBox(
      height: cellHeight,
      child: _CalendarDayCell(
        date: date,
        today: today,
        selectedDay: selectedDay,
        activity: activityByDay[date],
        onTap: () => onDaySelected(date),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.today,
    required this.selectedDay,
    required this.activity,
    required this.onTap,
  });

  final DateTime date;
  final DateTime today;
  final DateTime? selectedDay;
  final DayActivity? activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isToday = isSameDay(date, today);
    final isSelected = selectedDay != null && isSameDay(date, selectedDay!);
    final isFuture = date.isAfter(today);
    final hasActivity = activity?.hasActivity ?? false;
    final count = activity?.transactionCount ?? 0;
    final dateKey = TransactionCalendar.dateKey(date);

    final Color background;
    final Color foreground;
    Border? border;
    if (isSelected) {
      background = scheme.primary;
      foreground = scheme.onPrimary;
    } else if (hasActivity) {
      background = scheme.secondaryContainer;
      foreground = scheme.onSecondaryContainer;
      if (isToday) border = Border.all(color: scheme.primary, width: 1.5);
    } else if (isFuture) {
      background = Colors.transparent;
      foreground = scheme.onSurface.withValues(alpha: 0.30);
    } else {
      background = Colors.transparent;
      foreground = isToday ? scheme.primary : scheme.onSurface;
      if (isToday) border = Border.all(color: scheme.primary, width: 1.5);
    }

    final dotColor = isSelected ? scheme.onPrimary : scheme.secondary;

    final semanticsParts = <String>[
      formatFullDate(date),
      if (isToday) 'Today',
      if (hasActivity) '$count ${count == 1 ? 'transaction' : 'transactions'}',
      if (isSelected) 'Selected',
    ];

    return Semantics(
      button: true,
      enabled: !isFuture,
      selected: isSelected,
      label: semanticsParts.join(', '),
      onTap: isFuture ? null : onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('calendar-day-$dateKey'),
          onTap: isFuture ? null : onTap,
          excludeFromSemantics: true,
          customBorder: const CircleBorder(),
          child: Center(
            child: ExcludeSemantics(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                  border: border,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: hasActivity ? 7 : 0),
                      child: Text(
                        '${date.day}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: isSelected || isToday || hasActivity
                              ? FontWeight.w800
                              : FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ),
                    if (hasActivity)
                      Positioned(
                        bottom: 6,
                        child: Container(
                          key: ValueKey('calendar-activity-$dateKey'),
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
