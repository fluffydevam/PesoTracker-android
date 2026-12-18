import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../state/expense_controller.dart';
import '../state/expense_scope.dart';
import '../widgets/budget_dialog.dart';
import '../widgets/page_header.dart';

/// Budget, storage, and data-management settings.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ExpenseScope.of(context);

    final budget = controller.monthlyBudgetCentavos;
    final transactions = controller.transactions;
    final transactionCount = transactions.length;
    final hasData = controller.hasAnyData;

    final eraseSubtitle = !hasData
        ? 'There is no saved data to erase.'
        : transactionCount == 0
        ? 'Delete your saved monthly budget.'
        : 'Delete $transactionCount '
              '${transactionCount == 1 ? 'transaction' : 'transactions'}'
              '${budget != null ? ' and your monthly budget' : ''}.';

    final disabledColor = scheme.onSurface.withValues(alpha: 0.38);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'Settings'),
              const SizedBox(height: 22),
              const _SectionLabel('Budget'),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  key: const Key('budget-settings-tile'),
                  onTap: () => showBudgetDialog(context, controller),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: _SettingsIcon(
                    icon: Icons.savings_rounded,
                    background: scheme.primaryContainer,
                    foreground: scheme.onPrimaryContainer,
                  ),
                  title: const Text('Monthly budget'),
                  subtitle: Text(
                    budget == null
                        ? 'No budget set'
                        : '${formatPesos(budget)} per month',
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const _SectionLabel('Data'),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: _SettingsIcon(
                        icon: Icons.smartphone_rounded,
                        background: scheme.secondaryContainer,
                        foreground: scheme.onSecondaryContainer,
                      ),
                      title: const Text('Stored on this device'),
                      subtitle: const Text(
                        'Your transactions stay on this phone. Nothing is '
                        'uploaded.',
                      ),
                    ),
                    const Divider(indent: 76),
                    ListTile(
                      key: const Key('erase-data-tile'),
                      enabled: hasData,
                      onTap: hasData
                          ? () => _confirmEraseAll(context, controller)
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: _SettingsIcon(
                        icon: Icons.delete_forever_rounded,
                        background: hasData
                            ? scheme.errorContainer
                            : scheme.surfaceContainerHighest,
                        foreground: hasData
                            ? scheme.onErrorContainer
                            : disabledColor,
                      ),
                      title: Text(
                        'Erase all data',
                        style: TextStyle(
                          color: hasData ? scheme.error : disabledColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(eraseSubtitle),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: hasData
                            ? scheme.onSurfaceVariant
                            : disabledColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SectionLabel('About'),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: _SettingsIcon(
                        icon: Icons.payments_rounded,
                        background: scheme.tertiaryContainer,
                        foreground: scheme.onTertiaryContainer,
                      ),
                      title: const Text('Currency'),
                      subtitle: const Text(
                        'Philippine peso (₱). Fixed in this version.',
                      ),
                    ),
                    const Divider(indent: 76),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/icon/pesotrack_icon.png',
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: const Text('PesoTrack'),
                      subtitle: const Text(
                        'Version 1.0.0 · Offline expense tracker',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmEraseAll(
    BuildContext context,
    ExpenseController controller,
  ) async {
    final transactionCount = controller.transactions.length;
    final hasBudget = controller.monthlyBudgetCentavos != null;

    final details = <String>[
      if (transactionCount > 0)
        '$transactionCount '
            '${transactionCount == 1 ? 'transaction' : 'transactions'}',
      if (hasBudget) 'your monthly budget',
    ].join(' and ');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Erase all data?'),
          content: Text(
            'This permanently deletes $details. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Erase everything'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.clearAllData();
    } catch (_) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't erase your data. Please try again."),
        ),
      );
      return;
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(content: Text('All data erased')));
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
        ),
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({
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
