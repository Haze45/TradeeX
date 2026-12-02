import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';
class GetPortfolio {
  final PortfolioRepository repository;

  const GetPortfolio(this.repository);

  Future<PortfolioEntity> call() {
    return repository.getPortfolio();
  }
}
