import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';

class WatchAllPrices {
  final MarketRepository repository;

  const WatchAllPrices(this.repository);

  Stream<MarketPriceEntity> call() {
    return repository.watchAllPrices();
  }
}
