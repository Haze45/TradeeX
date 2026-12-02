class MarketPriceEntity {
  final String symbol;
  final int lastPricePaise;
  final int previousClosePaise;
  final int previousTickPricePaise;
  final DateTime updatedAt;

  const MarketPriceEntity({
    required this.symbol,
    required this.lastPricePaise,
    required this.previousClosePaise,
    required this.previousTickPricePaise,
    required this.updatedAt,
  });

  int get changePaise => lastPricePaise - previousClosePaise;

  double get changePercentage {
    if (previousClosePaise == 0) return 0;

    return (changePaise / previousClosePaise) * 100;
  }

  bool get isPositive => changePaise > 0;

  bool get isNegative => changePaise < 0;

  bool get isUnchanged => changePaise == 0;

  bool get tickMovedUp => lastPricePaise > previousTickPricePaise;

  bool get tickMovedDown => lastPricePaise < previousTickPricePaise;

  MarketPriceEntity copyWith({
    int? lastPricePaise,
    int? previousClosePaise,
    int? previousTickPricePaise,
    DateTime? updatedAt,
  }) {
    return MarketPriceEntity(
      symbol: symbol,
      lastPricePaise: lastPricePaise ?? this.lastPricePaise,
      previousClosePaise: previousClosePaise ?? this.previousClosePaise,
      previousTickPricePaise:
          previousTickPricePaise ?? this.previousTickPricePaise,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
