import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

class PortfolioEntity {
  final WalletEntity wallet;
  final List<HoldingEntity> holdings;

  PortfolioEntity({required this.wallet, required List<HoldingEntity> holdings})
    : holdings = List.unmodifiable(holdings);

  HoldingEntity? getHolding(String symbol) {
    for (final holding in holdings) {
      if (holding.symbol == symbol) {
        return holding;
      }
    }

    return null;
  }
}
