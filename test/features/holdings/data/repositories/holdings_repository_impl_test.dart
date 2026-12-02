import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/holdings/data/repositories/holdings_repository_impl.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

void main() {
  late _FakePortfolioRepository portfolioRepository;
  late _FakeMarketRepository marketRepository;
  late HoldingsRepositoryImpl repository;

  setUp(() {
    portfolioRepository = _FakePortfolioRepository();
    marketRepository = _FakeMarketRepository();

    repository = HoldingsRepositoryImpl(
      portfolioRepository: portfolioRepository,
      marketRepository: marketRepository,
    );
  });

  tearDown(() async {
    await portfolioRepository.dispose();
    await marketRepository.dispose();
  });

  group('getHoldings', () {
    test('returns positions using the latest market prices', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('RELIANCE', quantity: 2, investedPaise: 20000),
        _holding('TCS', quantity: 1, investedPaise: 30000),
      ]);

      marketRepository.latestPrices['RELIANCE'] = _price(
        'RELIANCE',
        lastPricePaise: 12000,
      );
      marketRepository.latestPrices['TCS'] = _price(
        'TCS',
        lastPricePaise: 35000,
      );

      final holdings = await repository.getHoldings();

      expect(holdings, hasLength(2));

      expect(holdings[0].symbol, 'RELIANCE');
      expect(holdings[0].quantity, 2);
      expect(holdings[0].totalInvestedPaise, 20000);
      expect(holdings[0].lastPricePaise, 12000);
      expect(holdings[0].currentValuePaise, 24000);

      expect(holdings[1].symbol, 'TCS');
      expect(holdings[1].quantity, 1);
      expect(holdings[1].lastPricePaise, 35000);
    });

    test(
      'omits a holding when its latest market price is unavailable',
      () async {
        portfolioRepository.currentPortfolio = _portfolio([
          _holding('RELIANCE', quantity: 2, investedPaise: 20000),
          _holding('TCS', quantity: 1, investedPaise: 30000),
        ]);

        marketRepository.latestPrices['RELIANCE'] = _price(
          'RELIANCE',
          lastPricePaise: 12000,
        );

        final holdings = await repository.getHoldings();

        expect(holdings, hasLength(1));
        expect(holdings.single.symbol, 'RELIANCE');
      },
    );
  });

  group('getHolding', () {
    test('returns the requested position', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('INFY', quantity: 3, investedPaise: 45000),
      ]);

      marketRepository.latestPrices['INFY'] = _price(
        'INFY',
        lastPricePaise: 16000,
      );

      final holding = await repository.getHolding('INFY');

      expect(holding, isNotNull);
      expect(holding!.symbol, 'INFY');
      expect(holding.quantity, 3);
      expect(holding.lastPricePaise, 16000);
      expect(holding.currentValuePaise, 48000);
    });

    test(
      'returns null when the portfolio does not contain the symbol',
      () async {
        portfolioRepository.currentPortfolio = _portfolio([
          _holding('INFY', quantity: 3, investedPaise: 45000),
        ]);

        final holding = await repository.getHolding('TCS');

        expect(holding, isNull);
      },
    );

    test('returns null when the requested stock has no market price', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('INFY', quantity: 3, investedPaise: 45000),
      ]);

      final holding = await repository.getHolding('INFY');

      expect(holding, isNull);
    });
  });

  group('watchHoldings', () {
    test('emits the portfolio using seeded market prices', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('RELIANCE', quantity: 2, investedPaise: 20000),
      ]);

      marketRepository.latestPrices['RELIANCE'] = _price(
        'RELIANCE',
        lastPricePaise: 12500,
      );

      final firstEmission = Completer<List<HoldingPositionEntity>>();

      final subscription = repository.watchHoldings().listen((holdings) {
        if (!firstEmission.isCompleted) {
          firstEmission.complete(holdings);
        }
      });

      portfolioRepository.emitPortfolio(
        _portfolio([_holding('RELIANCE', quantity: 2, investedPaise: 20000)]),
      );

      final holdings = await firstEmission.future.timeout(
        const Duration(seconds: 2),
      );

      expect(holdings, hasLength(1));
      expect(holdings.single.symbol, 'RELIANCE');
      expect(holdings.single.lastPricePaise, 12500);

      await subscription.cancel();
    });

    test('emits a new position when a held stock price changes', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('RELIANCE', quantity: 2, investedPaise: 20000),
      ]);

      marketRepository.latestPrices['RELIANCE'] = _price(
        'RELIANCE',
        lastPricePaise: 10000,
      );

      final firstEmission = Completer<List<HoldingPositionEntity>>();
      final priceUpdate = Completer<List<HoldingPositionEntity>>();

      var emissionCount = 0;

      final subscription = repository.watchHoldings().listen((holdings) {
        emissionCount++;

        if (emissionCount == 1 && !firstEmission.isCompleted) {
          firstEmission.complete(holdings);
        } else if (emissionCount == 2 && !priceUpdate.isCompleted) {
          priceUpdate.complete(holdings);
        }
      });

      portfolioRepository.emitPortfolio(
        _portfolio([_holding('RELIANCE', quantity: 2, investedPaise: 20000)]),
      );

      await firstEmission.future.timeout(const Duration(seconds: 2));

      marketRepository.emitPrice(
        _price(
          'RELIANCE',
          lastPricePaise: 11000,
          previousTickPricePaise: 10000,
        ),
      );

      final updatedHoldings = await priceUpdate.future.timeout(
        const Duration(seconds: 2),
      );

      expect(updatedHoldings, hasLength(1));
      expect(updatedHoldings.single.lastPricePaise, 11000);
      expect(updatedHoldings.single.currentValuePaise, 22000);

      await subscription.cancel();
    });

    test('updates positions when the portfolio changes', () async {
      portfolioRepository.currentPortfolio = _portfolio([
        _holding('RELIANCE', quantity: 1, investedPaise: 10000),
      ]);

      marketRepository.latestPrices['RELIANCE'] = _price(
        'RELIANCE',
        lastPricePaise: 11000,
      );
      marketRepository.latestPrices['TCS'] = _price(
        'TCS',
        lastPricePaise: 35000,
      );

      final firstEmission = Completer<List<HoldingPositionEntity>>();
      final portfolioUpdate = Completer<List<HoldingPositionEntity>>();

      var emissionCount = 0;

      final subscription = repository.watchHoldings().listen((holdings) {
        emissionCount++;

        if (emissionCount == 1 && !firstEmission.isCompleted) {
          firstEmission.complete(holdings);
        } else if (emissionCount == 2 && !portfolioUpdate.isCompleted) {
          portfolioUpdate.complete(holdings);
        }
      });

      portfolioRepository.emitPortfolio(
        _portfolio([_holding('RELIANCE', quantity: 1, investedPaise: 10000)]),
      );

      await firstEmission.future.timeout(const Duration(seconds: 2));

      portfolioRepository.emitPortfolio(
        _portfolio([
          _holding('RELIANCE', quantity: 1, investedPaise: 10000),
          _holding('TCS', quantity: 2, investedPaise: 60000),
        ]),
      );

      final updatedHoldings = await portfolioUpdate.future.timeout(
        const Duration(seconds: 2),
      );

      expect(updatedHoldings, hasLength(2));
      expect(
        updatedHoldings.map((holding) => holding.symbol),
        containsAll(['RELIANCE', 'TCS']),
      );

      await subscription.cancel();
    });
  });
}

PortfolioEntity _portfolio(List<HoldingEntity> holdings) {
  return PortfolioEntity(
    wallet: const WalletEntity(balancePaise: 50000000),
    holdings: holdings,
  );
}

HoldingEntity _holding(
  String symbol, {
  required int quantity,
  required int investedPaise,
}) {
  return HoldingEntity(
    symbol: symbol,
    quantity: quantity,
    totalInvestedPaise: investedPaise,
  );
}

MarketPriceEntity _price(
  String symbol, {
  required int lastPricePaise,
  int previousTickPricePaise = 10000,
}) {
  return MarketPriceEntity(
    symbol: symbol,
    lastPricePaise: lastPricePaise,
    previousClosePaise: 10000,
    previousTickPricePaise: previousTickPricePaise,
    updatedAt: DateTime.utc(2026, 1, 1),
  );
}

class _FakePortfolioRepository implements PortfolioRepository {
  final StreamController<PortfolioEntity> _controller =
      StreamController<PortfolioEntity>.broadcast();

  PortfolioEntity currentPortfolio = _portfolio([]);

  void emitPortfolio(PortfolioEntity portfolio) {
    currentPortfolio = portfolio;
    _controller.add(portfolio);
  }

  @override
  Future<PortfolioEntity> getPortfolio() async => currentPortfolio;

  @override
  Stream<PortfolioEntity> watchPortfolio() => _controller.stream;

  @override
  Future<List<OrderEntity>> getOrderHistory() async => [];

  @override
  Future<void> commitOrder({
    required PortfolioEntity portfolio,
    required OrderEntity order,
  }) async {
    currentPortfolio = portfolio;
    _controller.add(portfolio);
  }

  Future<void> dispose() => _controller.close();
}

class _FakeMarketRepository implements MarketRepository {
  final Map<String, MarketPriceEntity> latestPrices = {};

  final StreamController<MarketPriceEntity> _controller =
      StreamController<MarketPriceEntity>.broadcast();

  final List<StockEntity> _stocks = const [
    StockEntity(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries',
      startingPricePaise: 10000,
    ),
    StockEntity(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      startingPricePaise: 30000,
    ),
    StockEntity(
      symbol: 'INFY',
      companyName: 'Infosys',
      startingPricePaise: 15000,
    ),
  ];

  void emitPrice(MarketPriceEntity price) {
    latestPrices[price.symbol] = price;
    _controller.add(price);
  }

  @override
  List<StockEntity> getAvailableStocks() => _stocks;

  @override
  MarketPriceEntity? getLatestPrice(String symbol) => latestPrices[symbol];

  @override
  Stream<MarketPriceEntity> watchAllPrices() => _controller.stream;

  @override
  Stream<MarketPriceEntity> watchPrice(String symbol) {
    return _controller.stream.where((price) => price.symbol == symbol);
  }

  Future<void> dispose() => _controller.close();
}
