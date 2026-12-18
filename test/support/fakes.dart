import 'package:flutter_application_1/data/transaction_repository.dart';
import 'package:flutter_application_1/models/app_settings.dart';
import 'package:flutter_application_1/models/transaction_category.dart';
import 'package:flutter_application_1/models/transaction_record.dart';

/// In-memory repository used by tests. It can simulate storage failures and
/// slow saves.
class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository({
    List<TransactionRecord> transactions = const [],
    AppSettings settings = const AppSettings(),
    this.saveDelay = Duration.zero,
  }) : snapshot = LedgerSnapshot(
         transactions: List.unmodifiable(transactions),
         settings: settings,
       );

  LedgerSnapshot snapshot;
  bool failNextLoad = false;
  bool failNextSave = false;
  Duration saveDelay;
  int loadCount = 0;
  int saveCount = 0;

  @override
  Future<LedgerSnapshot> load() async {
    loadCount += 1;
    if (failNextLoad) {
      failNextLoad = false;
      throw const LedgerStorageException('Simulated load failure');
    }
    return snapshot;
  }

  @override
  Future<void> save(LedgerSnapshot next) async {
    if (saveDelay > Duration.zero) {
      await Future<void>.delayed(saveDelay);
    }
    if (failNextSave) {
      failNextSave = false;
      throw const LedgerStorageException('Simulated save failure');
    }
    saveCount += 1;
    snapshot = LedgerSnapshot(
      transactions: List.unmodifiable(next.transactions),
      settings: next.settings,
    );
  }
}

/// Builds a transaction with sensible defaults for tests.
TransactionRecord makeTransaction({
  String id = 't1',
  TransactionType type = TransactionType.expense,
  int amountCentavos = 10000,
  String? categoryId,
  DateTime? date,
  DateTime? createdAt,
  String note = '',
}) {
  return TransactionRecord(
    id: id,
    type: type,
    amountCentavos: amountCentavos,
    categoryId:
        categoryId ??
        (type == TransactionType.expense ? 'expense_food' : 'income_salary'),
    date: date ?? DateTime(2026, 12, 18),
    createdAt: createdAt ?? DateTime(2026, 12, 18, 9),
    note: note,
  );
}
