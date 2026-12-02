import 'dart:async';

import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

class HoldingsRepositoryImpl implements HoldingsRepository {
  final PortfolioRepository portfolioRepository;
  final MarketRepository marketRepository;

  HoldingsRepositoryImpl({
    required this.portfolioRepository,
    required this.marketRepository,
  });

  @override
  Future<List<HoldingPositionEntity>> getHoldings() async {
    final portfolio = await portfolioRepository.getPortfolio();
    final prices = <String, MarketPriceEntity>{};

    for (final holding in portfolio.holdings) {
      final price = marketRepository.getLatestPrice(holding.symbol);

      if (price != null) {
        prices[holding.symbol] = price;
      }
    }

    return _buildPositions(portfolio, prices);
  }

  @override
  Future<HoldingPositionEntity?> getHolding(String symbol) async {
    final portfolio = await portfolioRepository.getPortfolio();
    final holding = portfolio.getHolding(symbol);

    if (holding == null) return null;

    final price = marketRepository.getLatestPrice(symbol);

    if (price == null) return null;

    return HoldingPositionEntity(
      symbol: holding.symbol,
      quantity: holding.quantity,
      totalInvestedPaise: holding.totalInvestedPaise,
      lastPricePaise: price.lastPricePaise,
    );
  }

  @override
  Stream<List<HoldingPositionEntity>> watchHoldings() {
    return Stream<List<HoldingPositionEntity>>.multi((output) {
      PortfolioEntity? currentPortfolio;

      final prices = <String, MarketPriceEntity>{};

      // Seed prices so the first portfolio snapshot can be displayed
      // without waiting for the next market tick.
      for (final stock in marketRepository.getAvailableStocks()) {
        final latest = marketRepository.getLatestPrice(stock.symbol);

        if (latest != null) {
          prices[stock.symbol] = latest;
        }
      }

      StreamSubscription<PortfolioEntity>? portfolioSubscription;
      StreamSubscription<MarketPriceEntity>? priceSubscription;

      var cancelled = false;

      void emitIfReady() {
        if (cancelled || currentPortfolio == null) return;

        output.add(_buildPositions(currentPortfolio!, prices));
      }

      portfolioSubscription = portfolioRepository.watchPortfolio().listen((
        portfolio,
      ) {
        currentPortfolio = portfolio;
        emitIfReady();
      }, onError: output.addError);

      priceSubscription = marketRepository.watchAllPrices().listen((price) {
        prices[price.symbol] = price;

        // Ignore price updates for stocks that are not held.
        // This avoids unnecessary holdings-list emissions.
        final portfolio = currentPortfolio;
        if (portfolio == null || portfolio.getHolding(price.symbol) == null) {
          return;
        }

        emitIfReady();
      }, onError: output.addError);

      output.onCancel = () async {
        cancelled = true;
        await portfolioSubscription?.cancel();
        await priceSubscription?.cancel();
      };
    });
  }

  List<HoldingPositionEntity> _buildPositions(
    PortfolioEntity portfolio,
    Map<String, MarketPriceEntity> prices,
  ) {
    final positions = <HoldingPositionEntity>[];

    for (final holding in portfolio.holdings) {
      final price = prices[holding.symbol];

      if (price == null) continue;

      positions.add(
        HoldingPositionEntity(
          symbol: holding.symbol,
          quantity: holding.quantity,
          totalInvestedPaise: holding.totalInvestedPaise,
          lastPricePaise: price.lastPricePaise,
        ),
      );
    }

    return List.unmodifiable(positions);
  }
}
