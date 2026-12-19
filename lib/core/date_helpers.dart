import 'package:intl/intl.dart';

final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');
final DateFormat _monthDayLongFormat = DateFormat('MMMM d');
final DateFormat _fullDateFormat = DateFormat('MMMM d, y');
final DateFormat _monthDayFormat = DateFormat('MMM d');
final DateFormat _monthDayYearFormat = DateFormat('MMM d, y');
final DateFormat _weekdayMonthDayFormat = DateFormat('EEEE, MMM d');
final DateFormat _weekdayMonthDayYearFormat = DateFormat('EEEE, MMM d, y');

/// Strips the time of day from [value].
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Returns the first day of the month containing [value].
DateTime monthOf(DateTime value) => DateTime(value.year, value.month);

/// Adds (or subtracts) months while always returning the first of the month.
DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

/// Adds (or subtracts) days from [value], ignoring daylight-saving shifts.
DateTime addDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Example: `December 2026`.
String formatMonthYear(DateTime month) => _monthYearFormat.format(month);

/// Example: `December 18, 2026`.
String formatFullDate(DateTime date) => _fullDateFormat.format(date);

/// Example: `December 18`.
String formatMonthDay(DateTime date) => _monthDayLongFormat.format(date);

/// Example: `Friday, Dec 18, 2026`.
String formatWeekdayDate(DateTime date) =>
    _weekdayMonthDayYearFormat.format(date);

/// Short date such as `Dec 18`, including the year when it differs from
/// [today]'s year.
String formatShortDate(DateTime date, {DateTime? today}) {
  final reference = today ?? DateTime.now();
  if (date.year == reference.year) return _monthDayFormat.format(date);
  return _monthDayYearFormat.format(date);
}

/// Heading used to group transactions by day: `Today`, `Yesterday`, or a
/// weekday and date such as `Friday, Dec 18`.
String formatDateHeading(DateTime date, {required DateTime today}) {
  final day = dateOnly(date);
  final baseDay = dateOnly(today);

  if (isSameDay(day, baseDay)) return 'Today';
  if (isSameDay(day, addDays(baseDay, -1))) return 'Yesterday';
  if (day.year == baseDay.year) return _weekdayMonthDayFormat.format(day);
  return _weekdayMonthDayYearFormat.format(day);
}
