import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';
class GetOrderHistory {
  final PortfolioRepository repository;

  const GetOrderHistory(this.repository);

  Future<List<OrderEntity>> call() {
    return repository.getOrderHistory();
  }
}
