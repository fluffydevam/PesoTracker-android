import 'package:material_ui/material_ui.dart';

enum TransactionType { expense, income }

/// A category that a transaction can belong to.
///
/// Categories are presets in this version, so they can safely live in code.
@immutable
class TransactionCategory {
  const TransactionCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.type,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final TransactionType type;
}

const List<TransactionCategory> expenseCategories = [
  TransactionCategory(
    id: 'expense_food',
    label: 'Food & Dining',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFE0654A),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_groceries',
    label: 'Groceries',
    icon: Icons.shopping_basket_rounded,
    color: Color(0xFF4E9E70),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_transport',
    label: 'Transport',
    icon: Icons.directions_bus_rounded,
    color: Color(0xFF2B768D),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_bills',
    label: 'Bills & Utilities',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFD59A2F),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_load',
    label: 'Load & Internet',
    icon: Icons.wifi_rounded,
    color: Color(0xFF5B7FA6),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_shopping',
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFFD16C86),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_health',
    label: 'Health',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFC24A3D),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_entertainment',
    label: 'Entertainment',
    icon: Icons.movie_rounded,
    color: Color(0xFF7D6BC0),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_education',
    label: 'Education',
    icon: Icons.school_rounded,
    color: Color(0xFF2E9A97),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_rent',
    label: 'Rent',
    icon: Icons.home_rounded,
    color: Color(0xFFB07C3E),
    type: TransactionType.expense,
  ),
  TransactionCategory(
    id: 'expense_other',
    label: 'Other',
    icon: Icons.more_horiz_rounded,
    color: Color(0xFF64748B),
    type: TransactionType.expense,
  ),
];

const List<TransactionCategory> incomeCategories = [
  TransactionCategory(
    id: 'income_salary',
    label: 'Salary',
    icon: Icons.work_rounded,
    color: Color(0xFF2B8257),
    type: TransactionType.income,
  ),
  TransactionCategory(
    id: 'income_allowance',
    label: 'Allowance',
    icon: Icons.account_balance_wallet_rounded,
    color: Color(0xFF3A9A82),
    type: TransactionType.income,
  ),
  TransactionCategory(
    id: 'income_freelance',
    label: 'Freelance',
    icon: Icons.laptop_rounded,
    color: Color(0xFF3F7FA3),
    type: TransactionType.income,
  ),
  TransactionCategory(
    id: 'income_gift',
    label: 'Gift',
    icon: Icons.card_giftcard_rounded,
    color: Color(0xFFC96A8A),
    type: TransactionType.income,
  ),
  TransactionCategory(
    id: 'income_other',
    label: 'Other Income',
    icon: Icons.payments_rounded,
    color: Color(0xFF5E8F78),
    type: TransactionType.income,
  ),
];

const List<TransactionCategory> allCategories = [
  ...expenseCategories,
  ...incomeCategories,
];

final Map<String, TransactionCategory> _categoriesById = {
  for (final category in allCategories) category.id: category,
};

/// Categories available for the given transaction [type].
List<TransactionCategory> categoriesFor(TransactionType type) =>
    type == TransactionType.expense ? expenseCategories : incomeCategories;

/// Looks up a category, falling back to `Other` when an id is unknown or
/// belongs to the other transaction type.
TransactionCategory categoryFor(TransactionType type, String id) {
  final match = _categoriesById[id];
  if (match != null && match.type == type) return match;
  final fallbackId = type == TransactionType.expense
      ? 'expense_other'
      : 'income_other';
  return _categoriesById[fallbackId]!;
}

/// Whether [id] is a valid preset category for [type].
bool isPresetCategory(TransactionType type, String id) {
  final match = _categoriesById[id];
  return match != null && match.type == type;
}
