import 'package:material_ui/material_ui.dart';

import '../core/date_helpers.dart';
import '../state/expense_scope.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';
import 'transaction_form_screen.dart';
import 'transactions_screen.dart';

/// Hosts the three tabs, the shared selected month, and the Add button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _initialized = false;
  late DateTime _selectedMonth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    _initialized = true;
    _selectedMonth = monthOf(ExpenseScope.read(context).today);
  }

  void _goToPreviousMonth() {
    setState(() => _selectedMonth = addMonths(_selectedMonth, -1));
  }

  void _goToNextMonth() {
    final currentMonth = monthOf(ExpenseScope.read(context).today);
    if (_selectedMonth.isBefore(currentMonth)) {
      setState(() => _selectedMonth = addMonths(_selectedMonth, 1));
    }
  }

  void _openAddTransaction() {
    openTransactionForm(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ExpenseScope.read(context);
    final currentMonth = monthOf(controller.today);
    final onNextMonth = _selectedMonth.isBefore(currentMonth)
        ? _goToNextMonth
        : null;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tabIndex,
          children: [
            OverviewScreen(
              selectedMonth: _selectedMonth,
              onPreviousMonth: _goToPreviousMonth,
              onNextMonth: onNextMonth,
              onSeeAll: () => setState(() => _tabIndex = 1),
              onAddTransaction: _openAddTransaction,
            ),
            TransactionsScreen(
              selectedMonth: _selectedMonth,
              onPreviousMonth: _goToPreviousMonth,
              onNextMonth: onNextMonth,
              onAddTransaction: _openAddTransaction,
            ),
            const SettingsScreen(),
          ],
        ),
      ),
      floatingActionButton: _tabIndex == 2
          ? null
          : FloatingActionButton.extended(
              tooltip: 'Add transaction',
              onPressed: _openAddTransaction,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (index) => setState(() => _tabIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard_rounded),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Transactions',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
