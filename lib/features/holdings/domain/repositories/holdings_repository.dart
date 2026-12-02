import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';

abstract interface class HoldingsRepository {
  Future<List<HoldingPositionEntity>> getHoldings();

  Stream<List<HoldingPositionEntity>> watchHoldings();

  Future<HoldingPositionEntity?> getHolding(String symbol);
}
