import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/repositories/holdings_repository.dart';

class WatchHoldings {
  final HoldingsRepository repository;

  const WatchHoldings(this.repository);

  Stream<List<HoldingPositionEntity>> call() {
    return repository.watchHoldings();
  }
}
