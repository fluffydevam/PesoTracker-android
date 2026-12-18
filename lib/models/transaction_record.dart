import 'dart:math';

import 'transaction_category.dart';

/// One recorded expense or income.
///
/// Amounts are stored as integer centavos so totals never suffer from
/// floating-point rounding errors.
class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.type,
    required this.amountCentavos,
    required this.categoryId,
    required this.date,
    required this.createdAt,
    this.note = '',
  }) : assert(id != ''),
       assert(amountCentavos > 0);

  final String id;
  final TransactionType type;
  final int amountCentavos;
  final String categoryId;

  /// The calendar day the transaction belongs to.
  final DateTime date;

  /// When the record was first created; used to order entries on the same day.
  final DateTime createdAt;

  final String note;

  static final Random _random = Random();

  /// Generates an id that is unique enough for a single-device ledger.
  static String generateId(DateTime now) {
    final time = now.microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(0x7fffffff).toRadixString(36);
    return '$time-$salt';
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'amountCentavos': amountCentavos,
    'categoryId': categoryId,
    'date': date.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'note': note,
  };

  factory TransactionRecord.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Transaction id is missing.');
    }

    final rawType = json['type'];
    final type = rawType is String
        ? TransactionType.values.asNameMap()[rawType]
        : null;
    if (type == null) {
      throw FormatException('Unknown transaction type: $rawType');
    }

    final amountCentavos = json['amountCentavos'];
    if (amountCentavos is! int || amountCentavos <= 0) {
      throw FormatException('Invalid transaction amount: $amountCentavos');
    }

    final categoryId = json['categoryId'];
    if (categoryId is! String || categoryId.isEmpty) {
      throw const FormatException('Transaction category is missing.');
    }

    final rawDate = json['date'];
    final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
    if (date == null) {
      throw FormatException('Invalid transaction date: $rawDate');
    }

    final rawCreatedAt = json['createdAt'];
    final createdAt = rawCreatedAt is String
        ? DateTime.tryParse(rawCreatedAt)
        : null;
    if (createdAt == null) {
      throw FormatException('Invalid creation time: $rawCreatedAt');
    }

    final rawNote = json['note'];
    final note = rawNote is String ? rawNote : '';

    return TransactionRecord(
      id: id,
      type: type,
      amountCentavos: amountCentavos,
      categoryId: categoryId,
      date: date,
      createdAt: createdAt,
      note: note,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionRecord &&
        other.id == id &&
        other.type == type &&
        other.amountCentavos == amountCentavos &&
        other.categoryId == categoryId &&
        other.date == date &&
        other.createdAt == createdAt &&
        other.note == note;
  }

  @override
  int get hashCode =>
      Object.hash(id, type, amountCentavos, categoryId, date, createdAt, note);

  @override
  String toString() =>
      'TransactionRecord(id: $id, type: ${type.name}, '
      'amountCentavos: $amountCentavos, categoryId: $categoryId, '
      'date: $date, note: $note)';
}
