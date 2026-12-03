import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

class PortfolioModel {
  final int balancePaise;
  final List<HoldingEntity> holdings;

  const PortfolioModel({required this.balancePaise, required this.holdings});

  factory PortfolioModel.fromEntity(PortfolioEntity entity) {
    final model = PortfolioModel(
      balancePaise: entity.wallet.balancePaise,
      holdings: List<HoldingEntity>.of(entity.holdings),
    );

    model.validate();
    return model;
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

    final model = PortfolioModel(
      balancePaise: map['balancePaise'] as int,
      holdings: holdings,
    );

    model.validate();
    return model;
  }

  void validate() {
    if (balancePaise < 0) {
      throw const FormatException('Wallet balance cannot be negative.');
    }

    final supportedSymbols = StockConstants.stocks
        .map((stock) => stock.symbol)
        .toSet();

    final seenSymbols = <String>{};

    for (final holding in holdings) {
      if (!supportedSymbols.contains(holding.symbol)) {
        throw FormatException('Unsupported holding symbol: ${holding.symbol}');
      }

      if (!seenSymbols.add(holding.symbol)) {
        throw FormatException('Duplicate holding for ${holding.symbol}.');
      }

      if (holding.quantity <= 0) {
        throw FormatException('Invalid quantity for ${holding.symbol}.');
      }

      if (holding.totalInvestedPaise <= 0) {
        throw FormatException('Invalid invested amount for ${holding.symbol}.');
      }
    }
  }

  Map<String, dynamic> toMap() {
    validate();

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
    validate();

    return PortfolioEntity(
      wallet: WalletEntity(balancePaise: balancePaise),
      holdings: holdings,
    );
  }
}
