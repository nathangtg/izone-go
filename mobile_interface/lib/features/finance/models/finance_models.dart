/// `outstanding` is the raw display text from the iZone portal (e.g. "0.00"
/// or "(240.00)"), kept alongside the parsed `amount`/`isExcess` — those are
/// what UI should use for display logic.
class FeeEntry {
  final String category;
  final String outstanding;
  final double amount;
  final bool isExcess;

  FeeEntry({
    required this.category,
    required this.outstanding,
    required this.amount,
    required this.isExcess,
  });

  factory FeeEntry.fromJson(Map<String, dynamic> json) {
    return FeeEntry(
      category: json['category'] ?? '',
      outstanding: json['outstanding'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      isExcess: json['is_excess'] ?? false,
    );
  }
}

/// No due date, payment history, or invoice data anywhere in this endpoint
/// — only fee categories with amounts, plus two totals.
class FinanceResponse {
  final List<FeeEntry> fees;
  final double totalOutstanding;
  final double totalExcess;

  FinanceResponse({
    required this.fees,
    required this.totalOutstanding,
    required this.totalExcess,
  });

  factory FinanceResponse.fromJson(Map<String, dynamic> json) {
    final list = json['fees'] as List? ?? [];
    return FinanceResponse(
      fees: list
          .map((e) => FeeEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalOutstanding: (json['total_outstanding'] as num?)?.toDouble() ?? 0.0,
      totalExcess: (json['total_excess'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
