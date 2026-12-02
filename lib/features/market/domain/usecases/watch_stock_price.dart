import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';

class WatchStockPrice {
  final MarketRepository repository;

  const WatchStockPrice(this.repository);

  Stream<MarketPriceEntity> call(String symbol) {
    return repository.watchPrice(symbol);
  }
}
