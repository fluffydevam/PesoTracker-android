import 'package:material_ui/material_ui.dart';

/// Brand colors sampled from the PesoTrack app artwork: a navy tile with an
/// ocean-teal glow, a gold peso coin, a mint up arrow, and a coral down arrow.
abstract final class BrandColors {
  static const Color deepNavy = Color(0xFF15355C);
  static const Color navy = Color(0xFF1A4869);
  static const Color teal = Color(0xFF246A80);
  static const Color ocean = Color(0xFF277888);
  static const Color gold = Color(0xFFF2B13F);
  static const Color goldLight = Color(0xFFF8C453);
  static const Color goldHighlight = Color(0xFFFBE074);
  static const Color amber = Color(0xFFDA892B);
  static const Color mint = Color(0xFFB8E99B);
  static const Color leaf = Color(0xFF4C9E73);
  static const Color deepGreen = Color(0xFF2B7557);
  static const Color coral = Color(0xFFF9825E);
  static const Color coralDeep = Color(0xFFC64D45);
  static const Color cloud = Color(0xFFF2F7FA);
  static const Color ink = Color(0xFF102A3A);
}

/// Colors that carry financial meaning (separate from the main seed scheme).
@immutable
class FinanceColors extends ThemeExtension<FinanceColors> {
  const FinanceColors({
    required this.income,
    required this.expense,
    required this.warning,
  });

  final Color income;
  final Color expense;
  final Color warning;

  static FinanceColors of(BuildContext context) {
    final colors = Theme.of(context).extension<FinanceColors>();
    assert(colors != null, 'FinanceColors is missing from the app theme.');
    return colors!;
  }

  @override
  FinanceColors copyWith({Color? income, Color? expense, Color? warning}) {
    return FinanceColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warning: warning ?? this.warning,
    );
  }

  @override
  FinanceColors lerp(covariant ThemeExtension<FinanceColors>? other, double t) {
    if (other is! FinanceColors) return this;
    return FinanceColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

/// Builds the light and dark Material 3 themes.
abstract final class AppTheme {
  /// Ocean navy — the primary brand color on light surfaces.
  static const Color lightPrimary = Color(0xFF1B5876);

  /// Warm coin gold — the secondary accent.
  static const Color lightSecondary = Color(0xFFA56A12);

  /// Leaf green from the up arrow — the tertiary accent.
  static const Color lightTertiary = Color(0xFF3E8C69);

  static const Color lightBackground = Color(0xFFF2F7FA);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFD7E3EA);
  static const Color lightFieldFill = Color(0xFFEEF4F8);

  static const Color darkBackground = Color(0xFF0B1B2B);
  static const Color darkCard = Color(0xFF13293E);
  static const Color darkBorder = Color(0xFF24445E);
  static const Color darkFieldFill = Color(0xFF1A354D);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: BrandColors.navy,
      brightness: brightness,
    );

    if (isDark) {
      return base.copyWith(
        primary: const Color(0xFF7CC6DC),
        onPrimary: const Color(0xFF003544),
        primaryContainer: const Color(0xFF1E4E64),
        onPrimaryContainer: const Color(0xFFC9E9F4),
        secondary: const Color(0xFFF4C65B),
        onSecondary: const Color(0xFF412D00),
        secondaryContainer: const Color(0xFF5A431A),
        onSecondaryContainer: const Color(0xFFFFE08A),
        tertiary: const Color(0xFF8FD9AE),
        onTertiary: const Color(0xFF003824),
        tertiaryContainer: const Color(0xFF1F5239),
        onTertiaryContainer: const Color(0xFFC6F0D5),
        error: const Color(0xFFFFB4A8),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: darkBackground,
        onSurface: const Color(0xFFE3EDF4),
        onSurfaceVariant: const Color(0xFFA7BCCB),
        outline: const Color(0xFF708896),
        outlineVariant: const Color(0xFF2A475E),
        surfaceContainerLowest: const Color(0xFF071522),
        surfaceContainerLow: const Color(0xFF102235),
        surfaceContainer: const Color(0xFF142A3D),
        surfaceContainerHigh: const Color(0xFF1B3449),
        surfaceContainerHighest: const Color(0xFF233F56),
        inverseSurface: const Color(0xFFE3EDF4),
        onInverseSurface: BrandColors.ink,
        inversePrimary: lightPrimary,
        surfaceTint: const Color(0xFF7CC6DC),
      );
    }

    return base.copyWith(
      primary: lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFD3E8F0),
      onPrimaryContainer: const Color(0xFF0B3447),
      secondary: lightSecondary,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFFCE8B8),
      onSecondaryContainer: const Color(0xFF3F2A00),
      tertiary: lightTertiary,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFCDEDD9),
      onTertiaryContainer: const Color(0xFF0C3B28),
      error: const Color(0xFFB3413A),
      onError: Colors.white,
      errorContainer: const Color(0xFFFFDAD6),
      onErrorContainer: const Color(0xFF4A0F0B),
      surface: lightBackground,
      onSurface: BrandColors.ink,
      onSurfaceVariant: const Color(0xFF4C6575),
      outline: const Color(0xFF7C919F),
      outlineVariant: lightBorder,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF7FAFC),
      surfaceContainer: const Color(0xFFEBF2F7),
      surfaceContainerHigh: const Color(0xFFE4EEF4),
      surfaceContainerHighest: const Color(0xFFDDE9F0),
      inverseSurface: BrandColors.ink,
      onInverseSurface: const Color(0xFFEAF2F7),
      inversePrimary: const Color(0xFF9AD4E8),
      surfaceTint: lightPrimary,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = _scheme(brightness);

    final background = isDark ? darkBackground : lightBackground;
    final cardColor = isDark ? darkCard : lightCard;
    final borderColor = isDark ? darkBorder : lightBorder;
    final fieldFill = isDark ? darkFieldFill : lightFieldFill;

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: BorderSide(color: borderColor),
    );

    final financeColors = isDark
        ? const FinanceColors(
            income: Color(0xFF9BDD8B),
            expense: Color(0xFFFF9C82),
            warning: Color(0xFFF6C453),
          )
        : const FinanceColors(
            income: Color(0xFF2B8257),
            expense: Color(0xFFC24A3D),
            warning: Color(0xFFA56A12),
          );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
        prefixStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedTextStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDark
            ? const Color(0xFF234158)
            : const Color(0xFF102A3A),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF2F7FA),
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: const Color(0xFFF6C453),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: isDark
            ? const Color(0xFF233F56)
            : const Color(0xFFDDE9F0),
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleSmall: base.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      extensions: [financeColors],
    );
  }
}

/// Category colors are tuned for light surfaces; in dark mode they are lifted
/// slightly so icons and bars stay comfortable to read.
Color categoryDisplayColor(BuildContext context, Color color) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? Color.lerp(color, Colors.white, 0.28)! : color;
}
