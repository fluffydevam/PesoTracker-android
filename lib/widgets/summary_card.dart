import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../models/monthly_summary.dart';

/// The large balance card at the top of the Overview tab.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.summary});

  final MonthlySummary summary;

  /// Navy tile corners to the ocean-teal glow in the PesoTrack artwork.
  static const Color _gradientStart = Color(0xFF15355C);
  static const Color _gradientMid = Color(0xFF1A4869);
  static const Color _gradientEnd = Color(0xFF277888);

  /// Coin gold used for the card's brand details on the dark gradient.
  static const Color _gold = Color(0xFFF6C453);

  /// Mint from the up arrow and coral from the down arrow.
  static const Color _incomeAccent = Color(0xFFB8E99B);
  static const Color _expenseAccent = Color(0xFFFFAE94);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_gradientStart, _gradientMid, _gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _gradientStart.withValues(alpha: 0.30),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: const Text(
                  'BALANCE',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: _gold,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatPesos(summary.balanceCentavos),
              key: const Key('summary-balance-value'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                height: 1.15,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.16)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  icon: Icons.south_west_rounded,
                  label: 'Income',
                  amountCentavos: summary.incomeCentavos,
                  accent: _incomeAccent,
                  valueKey: const Key('summary-income-value'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _HeroMetric(
                  icon: Icons.north_east_rounded,
                  label: 'Expenses',
                  amountCentavos: summary.expenseCentavos,
                  accent: _expenseAccent,
                  valueKey: const Key('summary-expense-value'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.amountCentavos,
    required this.accent,
    required this.valueKey,
  });

  final IconData icon;
  final String label;
  final int amountCentavos;
  final Color accent;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.74),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatPesos(amountCentavos),
                  key: valueKey,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
