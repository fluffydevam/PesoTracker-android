import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/date_helpers.dart';
import '../core/money.dart';
import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import '../state/expense_scope.dart';
import '../widgets/delete_feedback.dart';

/// Pushes the add/edit form. When [transaction] is provided the form edits
/// that record; otherwise it creates a new one, optionally pre-dated to
/// [initialDate] (for example, when adding a transaction for a calendar day).
Future<void> openTransactionForm(
  BuildContext context, {
  TransactionRecord? transaction,
  DateTime? initialDate,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => TransactionFormScreen(
        transaction: transaction,
        initialDate: initialDate,
      ),
    ),
  );
}

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.transaction, this.initialDate});

  final TransactionRecord? transaction;

  /// Date used for a new transaction when one is being added. Ignored when
  /// [transaction] is set, since the existing record's date wins.
  final DateTime? initialDate;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _dateController;

  late TransactionType _type;
  String? _selectedCategoryId;
  String? _categoryError;
  late DateTime _date;
  late DateTime _today;
  bool _initialized = false;
  bool _busy = false;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.transaction;

    _type = existing?.type ?? TransactionType.expense;
    _selectedCategoryId =
        existing != null && isPresetCategory(existing.type, existing.categoryId)
        ? existing.categoryId
        : null;

    _amountController = TextEditingController(
      text: existing == null ? '' : centavosToInput(existing.amountCentavos),
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _dateController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    _initialized = true;
    final controller = ExpenseScope.read(context);
    _today = controller.today;
    final requested = widget.transaction?.date ?? widget.initialDate ?? _today;
    _date = dateOnly(requested.isAfter(_today) ? _today : requested);
    _dateController.text = formatFullDate(_date);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter an amount.';

    final centavos = parsePesoToCentavos(text);
    if (centavos == null) {
      return 'Enter a valid amount up to ₱999,999,999.99.';
    }
    if (centavos <= 0) return 'Amount must be greater than zero.';
    return null;
  }

  void _onTypeChanged(TransactionType type) {
    if (_busy || type == _type) return;
    setState(() {
      _type = type;
      _selectedCategoryId = null;
      _categoryError = null;
    });
  }

  void _selectCategory(String categoryId) {
    if (_busy) return;
    setState(() {
      _selectedCategoryId = categoryId;
      _categoryError = null;
    });
  }

  Future<void> _pickDate() async {
    if (_busy) return;

    final firstDate = DateTime(2000);
    final initialDate = _date.isAfter(_today)
        ? _today
        : _date.isBefore(firstDate)
        ? firstDate
        : _date;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: _today,
      helpText: 'Select transaction date',
    );

    if (picked == null || !mounted) return;
    setState(() {
      _date = dateOnly(picked);
      _dateController.text = formatFullDate(_date);
    });
  }

  Future<void> _submit() async {
    if (_busy) return;

    FocusScope.of(context).unfocus();

    final formIsValid = _formKey.currentState?.validate() ?? false;
    final hasCategory = _selectedCategoryId != null;
    if (!hasCategory) {
      setState(() => _categoryError = 'Choose a category.');
    }
    if (!formIsValid || !hasCategory) return;

    final amountCentavos = parsePesoToCentavos(_amountController.text);
    if (amountCentavos == null) return;

    final controller = ExpenseScope.read(context);
    final existing = widget.transaction;
    final now = controller.now;

    final record = TransactionRecord(
      id: existing?.id ?? TransactionRecord.generateId(now),
      type: _type,
      amountCentavos: amountCentavos,
      categoryId: _selectedCategoryId!,
      date: dateOnly(_date),
      createdAt: existing?.createdAt ?? now,
      note: _noteController.text.trim(),
    );

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);

    try {
      if (existing == null) {
        await controller.addTransaction(record);
      } else {
        await controller.updateTransaction(record);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showFailure(
        messenger,
        existing == null
            ? "Couldn't save the transaction. Please try again."
            : "Couldn't update the transaction. Please try again.",
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          existing == null ? 'Transaction saved' : 'Transaction updated',
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final transaction = widget.transaction;
    if (transaction == null || _busy) return;

    final category = categoryFor(transaction.type, transaction.categoryId);
    final typeLabel = transaction.type == TransactionType.expense
        ? 'expense'
        : 'income';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Delete transaction?'),
          content: Text(
            'This will remove the ${category.label} $typeLabel of '
            '${formatPesos(transaction.amountCentavos)}.',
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
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final controller = ExpenseScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);

    try {
      await controller.deleteTransaction(transaction.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showFailure(
        messenger,
        "Couldn't delete the transaction. Please try again.",
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    showTransactionDeletedSnackBar(
      messenger: messenger,
      controller: controller,
      record: transaction,
    );
  }

  void _showFailure(ScaffoldMessengerState messenger, String message) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories = categoriesFor(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit transaction' : 'Add transaction'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<TransactionType>(
                      segments: const [
                        ButtonSegment<TransactionType>(
                          value: TransactionType.expense,
                          label: Text('Expense'),
                          icon: Icon(Icons.north_east_rounded),
                        ),
                        ButtonSegment<TransactionType>(
                          value: TransactionType.income,
                          label: Text('Income'),
                          icon: Icon(Icons.south_west_rounded),
                        ),
                      ],
                      selected: {_type},
                      onSelectionChanged: _busy
                          ? null
                          : (selection) => _onTypeChanged(selection.first),
                      showSelectedIcon: false,
                      expandedInsets: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('amount-field'),
                      controller: _amountController,
                      enabled: !_busy,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: const [PesoAmountInputFormatter()],
                      textInputAction: TextInputAction.next,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₱ ',
                        hintText: '0.00',
                      ),
                      validator: _validateAmount,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Category',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in categories)
                          _CategoryChoice(
                            category: category,
                            selected: _selectedCategoryId == category.id,
                            onSelected: _busy
                                ? null
                                : () => _selectCategory(category.id),
                          ),
                      ],
                    ),
                    if (_categoryError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _categoryError!,
                        key: const Key('category-error'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('date-field'),
                      controller: _dateController,
                      readOnly: true,
                      enabled: !_busy,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(
                          Icons.calendar_today_rounded,
                          size: 20,
                        ),
                        suffixIcon: Icon(Icons.expand_more_rounded),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('note-field'),
                      controller: _noteController,
                      enabled: !_busy,
                      maxLength: 100,
                      maxLines: 2,
                      minLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'What was this for?',
                        prefixIcon: Icon(Icons.notes_rounded, size: 20),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _submit,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          _isEditing ? 'Save changes' : 'Save transaction',
                        ),
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: _busy ? null : _confirmDelete,
                          style: TextButton.styleFrom(
                            foregroundColor: scheme.error,
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Delete transaction'),
                        ),
                      ),
                    ],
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

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  final TransactionCategory category;
  final bool selected;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ChoiceChip(
      label: Text(category.label),
      avatar: Icon(
        category.icon,
        size: 18,
        color: selected
            ? scheme.onSecondaryContainer
            : categoryDisplayColor(context, category.color),
      ),
      selected: selected,
      showCheckmark: false,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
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
}
