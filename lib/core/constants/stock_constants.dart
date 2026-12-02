class StockConstants {
  StockConstants._();

  static const List<StockDefinition> stocks = [
    StockDefinition(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries',
      startingPricePaise: 145000,
    ),
    StockDefinition(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      startingPricePaise: 385000,
    ),
    StockDefinition(
      symbol: 'INFY',
      companyName: 'Infosys',
      startingPricePaise: 155000,
    ),
    StockDefinition(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank',
      startingPricePaise: 172000,
    ),
    StockDefinition(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank',
      startingPricePaise: 128000,
    ),
    StockDefinition(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      startingPricePaise: 82000,
    ),
    StockDefinition(
      symbol: 'ITC',
      companyName: 'ITC Limited',
      startingPricePaise: 45000,
    ),
    StockDefinition(
      symbol: 'LT',
      companyName: 'Larsen & Toubro',
      startingPricePaise: 355000,
    ),
    StockDefinition(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel',
      startingPricePaise: 185000,
    ),
    StockDefinition(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank',
      startingPricePaise: 115000,
    ),
  ];
}

class StockDefinition {
  final String symbol;
  final String companyName;

  // Prices are stored in paise.
  final int startingPricePaise;

  const StockDefinition({
    required this.symbol,
    required this.companyName,
    required this.startingPricePaise,
  });
}
