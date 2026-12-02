class HoldingPositionEntity {
  final String symbol;
  final int quantity;
  final int totalInvestedPaise;
  final int lastPricePaise;

  const HoldingPositionEntity({
    required this.symbol,
    required this.quantity,
    required this.totalInvestedPaise,
    required this.lastPricePaise,
  });

  /// Rounded average cost for display purposes only.

  int get averageCostPaise {
    if (quantity <= 0) return 0;

    final numerator =
        BigInt.from(totalInvestedPaise) + BigInt.from(quantity ~/ 2);

    return (numerator ~/ BigInt.from(quantity)).toInt();
  }

  /// Exact remaining cost basis.
  int get investedValuePaise => totalInvestedPaise;

  /// Current market value, in paise.

  int get currentValuePaise {
    final value = BigInt.from(lastPricePaise) * BigInt.from(quantity);

    if (value > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
      throw RangeError('Holding market value exceeds the supported limit.');
    }

    return value.toInt();
  }

  /// Unrealized profit or loss, in paise.
  int get profitLossPaise => currentValuePaise - investedValuePaise;

  /// Percentage return relative to the remaining cost basis.
  double get profitLossPercentage {
    if (investedValuePaise <= 0) return 0;

    return profitLossPaise / investedValuePaise * 100;
  }

  bool get isProfit => profitLossPaise > 0;

  bool get isLoss => profitLossPaise < 0;

  bool get isUnchanged => profitLossPaise == 0;
}
