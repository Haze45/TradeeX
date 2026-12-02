class HoldingEntity {
  final String symbol;
  final int quantity;

  /// Exact remaining cost basis, stored in paise.
  final int totalInvestedPaise;

  const HoldingEntity({
    required this.symbol,
    required this.quantity,
    required this.totalInvestedPaise,
  });

  /// Rounded average cost for display only.
  int get averageCostPaise {
    if (quantity <= 0) return 0;

    final numerator =
        BigInt.from(totalInvestedPaise) + BigInt.from(quantity ~/ 2);

    return (numerator ~/ BigInt.from(quantity)).toInt();
  }

  bool get isEmpty => quantity == 0;

  HoldingEntity copyWith({int? quantity, int? totalInvestedPaise}) {
    return HoldingEntity(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      totalInvestedPaise: totalInvestedPaise ?? this.totalInvestedPaise,
    );
  }
}
