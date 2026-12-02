class StockEntity {
  final String symbol;
  final String companyName;
  final int startingPricePaise;

  const StockEntity({
    required this.symbol,
    required this.companyName,
    required this.startingPricePaise,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is StockEntity && other.symbol == symbol;

  @override
  int get hashCode => symbol.hashCode;
}
