import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';

class MarketRepositoryImpl implements MarketRepository {
  final MockMarketFeed feed;

  MarketRepositoryImpl(this.feed);

  @override
  List<StockEntity> getAvailableStocks() {
    return List<StockEntity>.unmodifiable(
      StockConstants.stocks.map(
        (stock) => StockEntity(
          symbol: stock.symbol,
          companyName: stock.companyName,
          startingPricePaise: stock.startingPricePaise,
        ),
      ),
    );
  }

  @override
  Stream<MarketPriceEntity> watchPrice(String symbol) {
    return feed.watchPrice(symbol);
  }

  @override
  Stream<MarketPriceEntity> watchAllPrices() {
    return feed.watchAllPrices();
  }

  @override
  MarketPriceEntity? getLatestPrice(String symbol) {
    return feed.getLatestPrice(symbol);
  }

  /// Starts the one app-wide feed.
  void start() {
    feed.start();
  }

  /// Stops generating ticks without clearing the latest prices.
  void stop() {
    feed.stop();
  }

  /// Allows debug settings to change the tick rate.
  void setTicksPerSecondPerStock(int ticksPerSecond) {
    feed.setTicksPerSecondPerStock(ticksPerSecond);
  }

  int get ticksPerSecondPerStock => feed.ticksPerSecondPerStock;

  Future<void> dispose() => feed.dispose();
}
