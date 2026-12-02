import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trade_x/features/trading/domain/usecases/place_order.dart';

void main() {
  group('PlaceOrder', () {
    late FakePortfolioRepository portfolioRepository;
    late FakeMarketRepository marketRepository;
    late PlaceOrder placeOrder;

    final now = DateTime(2026, 1, 1);

    setUp(() {
      portfolioRepository = FakePortfolioRepository(
        PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 1000000),
          holdings: const [],
        ),
      );

      marketRepository = FakeMarketRepository(pricePaise: 100000);

      placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );
    });

    test('buy creates a holding and deducts wallet balance', () async {
      final order = await placeOrder(
        orderId: 'buy-1',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
        executedAt: now,
      );

      expect(order.totalValuePaise, 200000);
      expect(order.executionPricePaise, 100000);

      expect(portfolioRepository.portfolio.wallet.balancePaise, 800000);

      final holding = portfolioRepository.portfolio.getHolding('RELIANCE');

      expect(holding, isNotNull);
      expect(holding!.quantity, 2);
      expect(holding.totalInvestedPaise, 200000);
    });

    test('buy adds to an existing holding using exact cost basis', () async {
      portfolioRepository = FakePortfolioRepository(
        PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 1000000),
          holdings: const [
            HoldingEntity(
              symbol: 'RELIANCE',
              quantity: 2,
              totalInvestedPaise: 180000,
            ),
          ],
        ),
      );

      placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );

      await placeOrder(
        orderId: 'buy-2',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 3,
        executedAt: now,
      );

      final holding = portfolioRepository.portfolio.getHolding('RELIANCE')!;

      expect(holding.quantity, 5);
      expect(holding.totalInvestedPaise, 480000);
      expect(portfolioRepository.portfolio.wallet.balancePaise, 700000);
    });

    test('buy rejects insufficient wallet balance', () async {
      await expectLater(
        placeOrder(
          orderId: 'buy-insufficient',
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantity: 11,
          executedAt: now,
        ),
        throwsA(
          isA<DomainException>().having(
            (error) => error.code,
            'code',
            DomainErrorCode.insufficientBalance,
          ),
        ),
      );

      expect(portfolioRepository.committedOrders, isEmpty);
      expect(portfolioRepository.portfolio.wallet.balancePaise, 1000000);
    });

    test('rejects zero and negative quantities', () async {
      for (final quantity in [0, -1]) {
        await expectLater(
          placeOrder(
            orderId: 'invalid-$quantity',
            symbol: 'RELIANCE',
            side: OrderSide.buy,
            quantity: quantity,
            executedAt: now,
          ),
          throwsA(isA<DomainException>()),
        );
      }

      expect(portfolioRepository.committedOrders, isEmpty);
    });

    test('rejects unsupported stock symbols', () async {
      await expectLater(
        placeOrder(
          orderId: 'unknown-stock',
          symbol: 'UNKNOWN',
          side: OrderSide.buy,
          quantity: 1,
          executedAt: now,
        ),
        throwsA(
          isA<DomainException>().having(
            (error) => error.code,
            'code',
            DomainErrorCode.invalidSymbol,
          ),
        ),
      );
    });

    test('sell reduces holding quantity and credits wallet', () async {
      portfolioRepository = FakePortfolioRepository(
        PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 500000),
          holdings: const [
            HoldingEntity(
              symbol: 'RELIANCE',
              quantity: 5,
              totalInvestedPaise: 450000,
            ),
          ],
        ),
      );

      placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );

      await placeOrder(
        orderId: 'sell-1',
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        quantity: 2,
        executedAt: now,
      );

      final holding = portfolioRepository.portfolio.getHolding('RELIANCE')!;

      expect(holding.quantity, 3);
      expect(holding.totalInvestedPaise, 270000);
      expect(portfolioRepository.portfolio.wallet.balancePaise, 700000);
    });

    test('selling all shares removes the holding', () async {
      portfolioRepository = FakePortfolioRepository(
        PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 500000),
          holdings: const [
            HoldingEntity(
              symbol: 'RELIANCE',
              quantity: 2,
              totalInvestedPaise: 180000,
            ),
          ],
        ),
      );

      placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );

      await placeOrder(
        orderId: 'sell-all',
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        quantity: 2,
        executedAt: now,
      );

      expect(portfolioRepository.portfolio.getHolding('RELIANCE'), isNull);

      expect(portfolioRepository.portfolio.wallet.balancePaise, 700000);
    });

    test('sell rejects more shares than the user owns', () async {
      portfolioRepository = FakePortfolioRepository(
        PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 500000),
          holdings: const [
            HoldingEntity(
              symbol: 'RELIANCE',
              quantity: 2,
              totalInvestedPaise: 180000,
            ),
          ],
        ),
      );

      placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );

      await expectLater(
        placeOrder(
          orderId: 'sell-too-many',
          symbol: 'RELIANCE',
          side: OrderSide.sell,
          quantity: 3,
          executedAt: now,
        ),
        throwsA(
          isA<DomainException>().having(
            (error) => error.code,
            'code',
            DomainErrorCode.insufficientHoldings,
          ),
        ),
      );

      expect(portfolioRepository.committedOrders, isEmpty);
      expect(portfolioRepository.portfolio.getHolding('RELIANCE')!.quantity, 2);
    });

    test('uses the latest market price when the order executes', () async {
      marketRepository.setPrice(125000);

      final order = await placeOrder(
        orderId: 'latest-price',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
        executedAt: now,
      );

      expect(order.executionPricePaise, 125000);
      expect(order.totalValuePaise, 250000);
      expect(portfolioRepository.portfolio.wallet.balancePaise, 750000);
    });

    test('serializes simultaneous orders without losing an update', () async {
      final first = placeOrder(
        orderId: 'concurrent-1',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 4,
        executedAt: now,
      );

      final second = placeOrder(
        orderId: 'concurrent-2',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 4,
        executedAt: now,
      );

      await Future.wait([first, second]);

      final holding = portfolioRepository.portfolio.getHolding('RELIANCE');

      expect(holding, isNotNull);
      expect(holding!.quantity, 8);
      expect(holding.totalInvestedPaise, 800000);
      expect(portfolioRepository.portfolio.wallet.balancePaise, 200000);
      expect(portfolioRepository.committedOrders.length, 2);
    });

    test(
      'serializes concurrent orders from separate PlaceOrder instances',
      () async {
        final firstUseCase = PlaceOrder(
          portfolioRepository: portfolioRepository,
          marketRepository: marketRepository,
        );

        final secondUseCase = PlaceOrder(
          portfolioRepository: portfolioRepository,
          marketRepository: marketRepository,
        );

        final first = firstUseCase(
          orderId: 'separate-instance-1',
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantity: 4,
          executedAt: now,
        );

        final second = secondUseCase(
          orderId: 'separate-instance-2',
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantity: 4,
          executedAt: now,
        );

        await Future.wait([first, second]);

        final holding = portfolioRepository.portfolio.getHolding('RELIANCE');

        expect(holding, isNotNull);
        expect(holding!.quantity, 8);
        expect(holding.totalInvestedPaise, 800000);
        expect(portfolioRepository.portfolio.wallet.balancePaise, 200000);
        expect(portfolioRepository.committedOrders.length, 2);
      },
    );

    test('does not commit an order when the price is unavailable', () async {
      marketRepository.removePrice('RELIANCE');

      await expectLater(
        placeOrder(
          orderId: 'no-price',
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantity: 1,
          executedAt: now,
        ),
        throwsA(isA<DomainException>()),
      );

      expect(portfolioRepository.committedOrders, isEmpty);
    });
  });
}

class FakePortfolioRepository implements PortfolioRepository {
  PortfolioEntity portfolio;
  final List<OrderEntity> committedOrders = [];

  FakePortfolioRepository(this.portfolio);

  @override
  Future<PortfolioEntity> getPortfolio() async {
    // Yield once so concurrent calls can overlap if the use case
    // does not serialize the complete transaction.
    await Future<void>.delayed(Duration.zero);
    return portfolio;
  }

  @override
  Future<void> commitOrder({
    required PortfolioEntity portfolio,
    required OrderEntity order,
  }) async {
    await Future<void>.delayed(Duration.zero);
    this.portfolio = portfolio;
    committedOrders.add(order);
  }

  @override
  Future<List<OrderEntity>> getOrderHistory() async {
    return List.unmodifiable(committedOrders);
  }

  @override
  Stream<PortfolioEntity> watchPortfolio() {
    return Stream.value(portfolio);
  }
}

class FakeMarketRepository implements MarketRepository {
  final Map<String, MarketPriceEntity> _prices = {};

  FakeMarketRepository({required int pricePaise}) {
    for (final stock in StockConstants.stocks) {
      _prices[stock.symbol] = _createPrice(stock.symbol, pricePaise);
    }
  }

  MarketPriceEntity _createPrice(String symbol, int pricePaise) {
    return MarketPriceEntity(
      symbol: symbol,
      lastPricePaise: pricePaise,
      previousClosePaise: pricePaise,
      previousTickPricePaise: pricePaise,
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  void setPrice(int pricePaise) {
    _prices['RELIANCE'] = _createPrice('RELIANCE', pricePaise);
  }

  void removePrice(String symbol) {
    _prices.remove(symbol);
  }

  @override
  List<StockEntity> getAvailableStocks() {
    return StockConstants.stocks.map((stock) {
      return StockEntity(
        symbol: stock.symbol,
        companyName: stock.companyName,
        startingPricePaise: stock.startingPricePaise,
      );
    }).toList();
  }

  @override
  MarketPriceEntity? getLatestPrice(String symbol) => _prices[symbol];

  @override
  Stream<MarketPriceEntity> watchPrice(String symbol) {
    final price = _prices[symbol];
    return price == null ? const Stream.empty() : Stream.value(price);
  }

  @override
  Stream<MarketPriceEntity> watchAllPrices() {
    return Stream.fromIterable(_prices.values);
  }
}
