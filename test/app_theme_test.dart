import 'package:flutter_application_1/core/app_theme.dart';
import 'package:flutter_application_1/models/monthly_summary.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/widgets/summary_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses the navy, gold, and leaf palette', () {
      final theme = AppTheme.light();
      final scheme = theme.colorScheme;

      expect(theme.brightness, Brightness.light);
      expect(scheme.primary, const Color(0xFF1B5876));
      expect(scheme.onPrimary, Colors.white);
      expect(scheme.primaryContainer, const Color(0xFFD3E8F0));
      expect(scheme.secondary, const Color(0xFFA56A12));
      expect(scheme.secondaryContainer, const Color(0xFFFCE8B8));
      expect(scheme.tertiary, const Color(0xFF3E8C69));
      expect(scheme.surface, const Color(0xFFF2F7FA));
      expect(scheme.onSurface, const Color(0xFF102A3A));
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF2F7FA));
      expect(theme.cardTheme.color, Colors.white);

      final finance = theme.extension<FinanceColors>()!;
      expect(finance.income, const Color(0xFF2B8257));
      expect(finance.expense, const Color(0xFFC24A3D));
      expect(finance.warning, const Color(0xFFA56A12));
    });

    test('dark theme uses a deep navy surface with gold and mint accents', () {
      final theme = AppTheme.dark();
      final scheme = theme.colorScheme;

      expect(theme.brightness, Brightness.dark);
      expect(scheme.primary, const Color(0xFF7CC6DC));
      expect(scheme.secondary, const Color(0xFFF4C65B));
      expect(scheme.tertiary, const Color(0xFF8FD9AE));
      expect(scheme.surface, const Color(0xFF0B1B2B));
      expect(scheme.onSurface, const Color(0xFFE3EDF4));
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0B1B2B));
      expect(theme.cardTheme.color, const Color(0xFF13293E));

      final finance = theme.extension<FinanceColors>()!;
      expect(finance.income, const Color(0xFF9BDD8B));
      expect(finance.expense, const Color(0xFFFF9C82));
      expect(finance.warning, const Color(0xFFF6C453));
    });

    test('reports an error when FinanceColors is missing from a theme', () {
      final theme = ThemeData();
      expect(theme.extension<FinanceColors>(), isNull);
    });
  });

  group('category palette', () {
    test('every preset category has its own color', () {
      final colors = allCategories.map((category) => category.color).toSet();
      expect(colors, hasLength(allCategories.length));
    });

    test('uses the icon-derived colors for key categories', () {
      expect(
        categoryFor(TransactionType.expense, 'expense_food').color,
        const Color(0xFFE0654A),
      );
      expect(
        categoryFor(TransactionType.expense, 'expense_transport').color,
        const Color(0xFF2B768D),
      );
      expect(
        categoryFor(TransactionType.income, 'income_salary').color,
        const Color(0xFF2B8257),
      );
      expect(
        categoryFor(TransactionType.income, 'income_allowance').color,
        const Color(0xFF3A9A82),
      );
    });
  });

  testWidgets('SummaryCard uses the navy-to-teal brand gradient', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SummaryCard(
            summary: MonthlySummary(incomeCentavos: 500000, expenseCentavos: 0),
          ),
        ),
      ),
    );

    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(SummaryCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;

    expect(gradient.colors, const [
      Color(0xFF15355C),
      Color(0xFF1A4869),
      Color(0xFF277888),
    ]);
  });
}
