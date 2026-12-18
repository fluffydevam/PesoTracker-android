import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/transaction_record.dart';

/// Everything that needs to survive an app restart.
class LedgerSnapshot {
  const LedgerSnapshot({
    required this.transactions,
    this.settings = const AppSettings(),
  });

  final List<TransactionRecord> transactions;
  final AppSettings settings;
}

/// Storage contract used by [ExpenseController].
///
/// Keeping this abstract makes it easy to swap local storage for another
/// backend later, and to use an in-memory fake in tests.
abstract interface class TransactionRepository {
  Future<LedgerSnapshot> load();

  Future<void> save(LedgerSnapshot snapshot);
}

/// Thrown when the local ledger cannot be read or written.
class LedgerStorageException implements Exception {
  const LedgerStorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'LedgerStorageException: $message';
}

/// Stores the whole ledger as one versioned JSON document on the device.
///
/// A personal ledger is small enough for one JSON document, and saving it in a
/// single write keeps transactions and settings consistent with each other.
class SharedPreferencesTransactionRepository implements TransactionRepository {
  SharedPreferencesTransactionRepository(this._preferences);

  static const int schemaVersion = 1;
  static const String storageKey = 'peso_track.ledger.v1';

  final SharedPreferences _preferences;

  @override
  Future<LedgerSnapshot> load() async {
    final String? raw;
    try {
      raw = _preferences.getString(storageKey);
    } catch (error) {
      throw LedgerStorageException('Could not read local storage.', error);
    }

    if (raw == null || raw.isEmpty) {
      return const LedgerSnapshot(transactions: []);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      // Unreadable data should never stop the app from opening.
      return const LedgerSnapshot(transactions: []);
    }

    if (decoded is! Map<String, dynamic>) {
      return const LedgerSnapshot(transactions: []);
    }

    final transactions = <TransactionRecord>[];
    final rawTransactions = decoded['transactions'];
    if (rawTransactions is List) {
      for (final item in rawTransactions) {
        if (item is! Map<String, dynamic>) continue;
        try {
          transactions.add(TransactionRecord.fromJson(item));
        } on FormatException {
          // Skip a single broken entry instead of discarding the whole ledger.
        }
      }
    }

    var settings = const AppSettings();
    final rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      try {
        settings = AppSettings.fromJson(rawSettings);
      } on FormatException {
        settings = const AppSettings();
      }
    }

    return LedgerSnapshot(
      transactions: List.unmodifiable(transactions),
      settings: settings,
    );
  }

  @override
  Future<void> save(LedgerSnapshot snapshot) async {
    final encoded = jsonEncode({
      'version': schemaVersion,
      'transactions': [
        for (final transaction in snapshot.transactions) transaction.toJson(),
      ],
      'settings': snapshot.settings.toJson(),
    });

    final bool saved;
    try {
      saved = await _preferences.setString(storageKey, encoded);
    } catch (error) {
      throw LedgerStorageException('Could not save to local storage.', error);
    }

    if (!saved) {
      throw const LedgerStorageException('Local storage rejected the save.');
    }
  }
}
