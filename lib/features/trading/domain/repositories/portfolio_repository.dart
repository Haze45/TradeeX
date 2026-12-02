import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';

abstract interface class PortfolioRepository {
  Future<PortfolioEntity> getPortfolio();

  Stream<PortfolioEntity> watchPortfolio();

  Future<List<OrderEntity>> getOrderHistory();

  Future<void> commitOrder({
    required PortfolioEntity portfolio,
    required OrderEntity order,
  });
}
