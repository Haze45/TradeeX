import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';

abstract interface class MarketRepository {
  List<StockEntity> getAvailableStocks();

  Stream<MarketPriceEntity> watchPrice(String symbol);

  Stream<MarketPriceEntity> watchAllPrices();

  MarketPriceEntity? getLatestPrice(String symbol);
}
