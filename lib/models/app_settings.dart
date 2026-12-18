/// User preferences that are stored together with the transaction ledger.
class AppSettings {
  const AppSettings({this.monthlyBudgetCentavos})
    : assert(monthlyBudgetCentavos == null || monthlyBudgetCentavos > 0);

  /// The recurring monthly spending limit, or `null` when no budget is set.
  final int? monthlyBudgetCentavos;

  Map<String, Object?> toJson() => {
    'monthlyBudgetCentavos': monthlyBudgetCentavos,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final rawBudget = json['monthlyBudgetCentavos'];
    if (rawBudget == null) return const AppSettings();
    if (rawBudget is! int || rawBudget <= 0) {
      throw FormatException('Invalid monthly budget: $rawBudget');
    }
    return AppSettings(monthlyBudgetCentavos: rawBudget);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.monthlyBudgetCentavos == monthlyBudgetCentavos;
  }

  @override
  int get hashCode => monthlyBudgetCentavos.hashCode;

  @override
  String toString() =>
      'AppSettings(monthlyBudgetCentavos: $monthlyBudgetCentavos)';
}
