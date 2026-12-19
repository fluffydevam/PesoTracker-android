import 'package:flutter_application_1/core/date_helpers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('month and day helpers', () {
    test('dateOnly removes the time of day', () {
      expect(
        dateOnly(DateTime(2026, 12, 18, 23, 59, 59)),
        DateTime(2026, 12, 18),
      );
    });

    test('monthOf returns the first day of the month', () {
      expect(monthOf(DateTime(2026, 12, 18)), DateTime(2026, 12));
    });

    test('addMonths rolls over years in both directions', () {
      expect(addMonths(DateTime(2026, 12), 1), DateTime(2027, 1));
      expect(addMonths(DateTime(2026, 1), -1), DateTime(2025, 12));
      expect(addMonths(DateTime(2026, 12), -11), DateTime(2026, 1));
      expect(addMonths(DateTime(2026, 12), 14), DateTime(2028, 2));
    });

    test('addDays handles month boundaries', () {
      expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    });

    test('isSameMonth and isSameDay compare only the relevant parts', () {
      expect(
        isSameMonth(DateTime(2026, 12, 1), DateTime(2026, 12, 31)),
        isTrue,
      );
      expect(
        isSameMonth(DateTime(2026, 12, 1), DateTime(2027, 12, 1)),
        isFalse,
      );
      expect(
        isSameDay(DateTime(2026, 12, 18, 1), DateTime(2026, 12, 18, 23)),
        isTrue,
      );
      expect(
        isSameDay(DateTime(2026, 12, 18), DateTime(2026, 12, 19)),
        isFalse,
      );
    });
  });

  group('formatting', () {
    test('formats month, full date, and short dates', () {
      final date = DateTime(2026, 12, 18);
      expect(formatMonthYear(DateTime(2026, 12)), 'December 2026');
      expect(formatWeekdayDate(date), 'Friday, Dec 18, 2026');
      expect(formatMonthDay(date), 'December 18');
      expect(formatFullDate(date), 'December 18, 2026');
      expect(formatShortDate(date, today: DateTime(2026, 12, 18)), 'Dec 18');
      expect(
        formatShortDate(DateTime(2025, 12, 18), today: date),
        'Dec 18, 2025',
      );
    });

    test('formats date headings for today, yesterday, and older dates', () {
      final today = DateTime(2026, 12, 18);

      expect(formatDateHeading(DateTime(2026, 12, 18), today: today), 'Today');
      expect(
        formatDateHeading(DateTime(2026, 12, 17), today: today),
        'Yesterday',
      );
      expect(
        formatDateHeading(DateTime(2026, 12, 16), today: today),
        'Wednesday, Dec 16',
      );
      expect(
        formatDateHeading(DateTime(2025, 12, 18), today: today),
        'Thursday, Dec 18, 2025',
      );
    });
  });
}
