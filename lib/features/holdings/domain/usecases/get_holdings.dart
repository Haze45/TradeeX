import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/repositories/holdings_repository.dart';

class GetHoldings {
  final HoldingsRepository repository;

  const GetHoldings(this.repository);

  Future<List<HoldingPositionEntity>> call() {
    return repository.getHoldings();
  }
}
