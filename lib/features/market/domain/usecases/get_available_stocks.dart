import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';

class GetAvailableStocks {
  final MarketRepository repository;

  const GetAvailableStocks(this.repository);

  List<StockEntity> call() {
    return repository.getAvailableStocks();
  }
}
