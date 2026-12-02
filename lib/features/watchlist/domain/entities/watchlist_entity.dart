class WatchlistEntity {
  final String id;
  final String name;
  final List<String> stockSymbols;
  final DateTime createdAt;
  final DateTime updatedAt;

  WatchlistEntity({
    required this.id,
    required this.name,
    required List<String> stockSymbols,
    required this.createdAt,
    required this.updatedAt,
  }) : stockSymbols = List.unmodifiable(stockSymbols);

  bool get isEmpty => stockSymbols.isEmpty;

  bool containsStock(String symbol) => stockSymbols.contains(symbol);

  WatchlistEntity copyWith({
    String? name,
    List<String>? stockSymbols,
    DateTime? updatedAt,
  }) {
    return WatchlistEntity(
      id: id,
      name: name ?? this.name,
      stockSymbols: stockSymbols ?? this.stockSymbols,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
