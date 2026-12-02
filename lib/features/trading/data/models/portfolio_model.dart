import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

class PortfolioModel {
  final int balancePaise;
  final List<HoldingEntity> holdings;

  const PortfolioModel({required this.balancePaise, required this.holdings});

  factory PortfolioModel.fromEntity(PortfolioEntity entity) {
    return PortfolioModel(
      balancePaise: entity.wallet.balancePaise,
      holdings: List<HoldingEntity>.of(entity.holdings),
    );
  }

  factory PortfolioModel.fromMap(Map<dynamic, dynamic> map) {
    final rawHoldings = map['holdings'];

    if (rawHoldings is! List) {
      throw const FormatException('Invalid portfolio holdings.');
    }

    final holdings = rawHoldings
        .map((raw) {
          if (raw is! Map) {
            throw const FormatException('Invalid holding record.');
          }

          return HoldingEntity(
            symbol: raw['symbol'] as String,
            quantity: raw['quantity'] as int,
            totalInvestedPaise: raw['totalInvestedPaise'] as int,
          );
        })
        .toList(growable: false);

    return PortfolioModel(
      balancePaise: map['balancePaise'] as int,
      holdings: holdings,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'balancePaise': balancePaise,
      'holdings': holdings
          .map((holding) {
            return {
              'symbol': holding.symbol,
              'quantity': holding.quantity,
              'totalInvestedPaise': holding.totalInvestedPaise,
            };
          })
          .toList(growable: false),
    };
  }

  PortfolioEntity toEntity() {
    return PortfolioEntity(
      wallet: WalletEntity(balancePaise: balancePaise),
      holdings: holdings,
    );
  }
}
