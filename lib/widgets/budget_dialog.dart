import 'package:material_ui/material_ui.dart';

import '../core/money.dart';
import '../state/expense_controller.dart';

/// Opens a dialog for setting, changing, or removing the recurring monthly
/// budget. The dialog saves the change itself and reports the result with a
/// snackbar on the screen underneath.
Future<void> showBudgetDialog(
  BuildContext context,
  ExpenseController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BudgetDialog(controller: controller),
  );
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.controller});

  final ExpenseController controller;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  bool _saving = false;
  String? _saveError;

  bool get _hasExistingBudget =>
      widget.controller.monthlyBudgetCentavos != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.controller.monthlyBudgetCentavos;
    _amountController = TextEditingController(
      text: existing == null ? '' : centavosToInput(existing),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a budget amount.';
    final centavos = parsePesoToCentavos(text);
    if (centavos == null) {
      return 'Enter a valid amount up to ₱999,999,999.99.';
    }
    if (centavos <= 0) return 'Budget must be greater than zero.';
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final centavos = parsePesoToCentavos(_amountController.text);
    if (centavos == null) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _saveError = null;
    });

    try {
      await widget.controller.setMonthlyBudget(centavos);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = "Couldn't save your budget. Please try again.";
      });
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(content: Text('Budget saved')));
  }

  Future<void> _remove() async {
    if (_saving) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _saveError = null;
    });

    try {
      await widget.controller.setMonthlyBudget(null);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = "Couldn't remove your budget. Please try again.";
      });
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(content: Text('Budget removed')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Monthly budget'),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Set one limit for your expenses each month. You can change '
                  'or remove it anytime.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const Key('budget-amount-field'),
                  controller: _amountController,
                  autofocus: true,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: const [PesoAmountInputFormatter()],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    labelText: 'Budget amount',
                    prefixText: '₱ ',
                    hintText: '0.00',
                  ),
                  validator: _validateAmount,
                ),
                if (_saveError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _saveError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (_hasExistingBudget)
            TextButton(
              onPressed: _saving ? null : _remove,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Remove'),
            ),
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
