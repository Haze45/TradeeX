import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/usecases/place_order.dart';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> portfolioBox;
  late Box<dynamic> ordersBox;
  late Box<dynamic> settingsBox;
  late PortfolioRepositoryImpl portfolioRepository;
  late _FakeMarketRepository marketRepository;

  Future<void> openTestDatabase() async {
    portfolioBox = await Hive.openBox<dynamic>(AppConstants.portfolioBox);
    ordersBox = await Hive.openBox<dynamic>(AppConstants.ordersBox);
    settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBox);

    portfolioRepository = PortfolioRepositoryImpl(
      portfolioDataSource: PortfolioLocalDataSource(portfolioBox),
      orderDataSource: OrderLocalDataSource(ordersBox),
      settingsBox: settingsBox,
    );

    marketRepository = _FakeMarketRepository(pricePaise: 100000);
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_integration_test_',
    );

    Hive.init(temporaryDirectory.path);
    await openTestDatabase();
  });

  tearDown(() async {
    await portfolioRepository.dispose();
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'buy and sell orders persist wallet, holdings and order history',
    () async {
      final placeOrder = PlaceOrder(
        portfolioRepository: portfolioRepository,
        marketRepository: marketRepository,
      );

      // Initial wallet is loaded from the real portfolio data source.
      final initialPortfolio = await portfolioRepository.getPortfolio();

      expect(
        initialPortfolio.wallet.balancePaise,
        AppConstants.initialWalletBalancePaise,
      );
      expect(initialPortfolio.holdings, isEmpty);

      // BUY 2 RELIANCE at ₹1,000 each.
      final buyOrder = await placeOrder(
        orderId: 'integration-buy-1',
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
        executedAt: DateTime.utc(2026, 1, 1, 10),
      );

      expect(buyOrder.totalValuePaise, 200000);

      var portfolio = await portfolioRepository.getPortfolio();
      var holding = portfolio.getHolding('RELIANCE');

      expect(portfolio.wallet.balancePaise, 49800000);
      expect(holding, isNotNull);
      expect(holding!.quantity, 2);
      expect(holding.totalInvestedPaise, 200000);

      // Change the market price before executing the sell.
      marketRepository.setPrice('RELIANCE', 120000);

      // SELL 1 RELIANCE at ₹1,200.
      final sellOrder = await placeOrder(
        orderId: 'integration-sell-1',
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        quantity: 1,
        executedAt: DateTime.utc(2026, 1, 1, 11),
      );

      expect(sellOrder.executionPricePaise, 120000);
      expect(sellOrder.totalValuePaise, 120000);

      portfolio = await portfolioRepository.getPortfolio();
      holding = portfolio.getHolding('RELIANCE');

      expect(portfolio.wallet.balancePaise, 49920000);
      expect(holding, isNotNull);
      expect(holding!.quantity, 1);
      expect(holding.totalInvestedPaise, 100000);

      // Both orders must be present in persisted order history.
      var orderHistory = await portfolioRepository.getOrderHistory();

      expect(orderHistory, hasLength(2));
      expect(
        orderHistory.map((order) => order.id),
        containsAll(['integration-buy-1', 'integration-sell-1']),
      );

      // Simulate an application restart by closing Hive and reopening
      // the same database directory.
      await portfolioRepository.dispose();
      await Hive.close();

      Hive.init(temporaryDirectory.path);
      await openTestDatabase();

      // Read from the newly created repository instance.
      portfolio = await portfolioRepository.getPortfolio();
      holding = portfolio.getHolding('RELIANCE');
      orderHistory = await portfolioRepository.getOrderHistory();

      expect(portfolio.wallet.balancePaise, 49920000);
      expect(holding, isNotNull);
      expect(holding!.quantity, 1);
      expect(holding.totalInvestedPaise, 100000);

      expect(orderHistory, hasLength(2));

      final persistedBuy = orderHistory.firstWhere(
        (order) => order.id == 'integration-buy-1',
      );
      final persistedSell = orderHistory.firstWhere(
        (order) => order.id == 'integration-sell-1',
      );

      expect(persistedBuy.side, OrderSide.buy);
      expect(persistedBuy.quantity, 2);
      expect(persistedBuy.executionPricePaise, 100000);

      expect(persistedSell.side, OrderSide.sell);
      expect(persistedSell.quantity, 1);
      expect(persistedSell.executionPricePaise, 120000);
    },
  );
}

class _FakeMarketRepository implements MarketRepository {
  final Map<String, MarketPriceEntity> _prices = {};

  _FakeMarketRepository({required int pricePaise}) {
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
      updatedAt: DateTime.utc(2026, 1, 1),
    );
  }

  void setPrice(String symbol, int pricePaise) {
    _prices[symbol] = _createPrice(symbol, pricePaise);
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

    if (price == null) {
      return const Stream<MarketPriceEntity>.empty();
    }

    return Stream.value(price);
  }

  @override
  Stream<MarketPriceEntity> watchAllPrices() {
    return Stream.fromIterable(_prices.values);
  }
}
