import 'package:material_ui/material_ui.dart';

import '../models/transaction_record.dart';
import '../state/expense_controller.dart';

/// Shows the "Transaction deleted" snackbar with an Undo action that saves the
/// record back through [controller].
void showTransactionDeletedSnackBar({
  required ScaffoldMessengerState messenger,
  required ExpenseController controller,
  required TransactionRecord record,
}) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: const Text('Transaction deleted'),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          try {
            await controller.addTransaction(record);
            if (!messenger.mounted) return;
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(
              const SnackBar(content: Text('Transaction restored')),
            );
          } catch (_) {
            if (!messenger.mounted) return;
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  "Couldn't restore the transaction. Please try again.",
                ),
              ),
            );
          }
        },
      ),
    ),
  );
}
