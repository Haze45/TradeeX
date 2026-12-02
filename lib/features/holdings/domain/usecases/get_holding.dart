import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/repositories/holdings_repository.dart';

class GetHolding {
  final HoldingsRepository repository;

  const GetHolding(this.repository);

  Future<HoldingPositionEntity?> call(String symbol) {
    return repository.getHolding(symbol);
  }
}
