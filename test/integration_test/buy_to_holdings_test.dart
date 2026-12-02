import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/app.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

void main() {
  late MockMarketFeed feed;
  late MarketRepositoryImpl marketRepository;
  late _FakePortfolioRepository portfolioRepository;

  setUp(() {
    feed = MockMarketFeed();
    marketRepository = MarketRepositoryImpl(feed);

    portfolioRepository = _FakePortfolioRepository(
      PortfolioEntity(
        wallet: const WalletEntity(
          balancePaise: AppConstants.initialWalletBalancePaise,
        ),
        holdings: const [],
      ),
    );
  });

  tearDown(() async {
    await portfolioRepository.dispose();
    await marketRepository.dispose();
  });

  testWidgets('user can buy a stock and see it in holdings', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketRepositoryProvider.overrideWithValue(marketRepository),
          portfolioRepositoryProvider.overrideWithValue(portfolioRepository),
        ],
        child: const TradingApp(),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Dashboard is displayed.
    expect(find.text('Welcome to TradePro'), findsOneWidget);

    // 2. Navigate to the live market.
    await tester.tap(find.text('Live Market'));
    await tester.pumpAndSettle();

    expect(find.text('Market'), findsOneWidget);

    // 3. Open the RELIANCE order ticket.
    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE Order'), findsOneWidget);
    expect(find.text('BUY RELIANCE'), findsOneWidget);

    // 4. The default quantity is one share. Submit the buy order.
    await tester.tap(find.text('BUY RELIANCE'));
    await tester.pumpAndSettle();

    // 5. Verify the confirmation screen.
    expect(find.text('Order executed successfully'), findsOneWidget);
    expect(find.text('Bought 1 shares of RELIANCE'), findsOneWidget);

    // 6. Verify the persisted portfolio state in the fake repository.
    final updatedPortfolio = await portfolioRepository.getPortfolio();

    expect(updatedPortfolio.holdings, hasLength(1));
    expect(updatedPortfolio.getHolding('RELIANCE')?.quantity, 1);

    final executedOrder = portfolioRepository.orders.single;

    expect(executedOrder.symbol, 'RELIANCE');
    expect(executedOrder.side, OrderSide.buy);
    expect(executedOrder.quantity, 1);

    expect(
      updatedPortfolio.wallet.balancePaise,
      AppConstants.initialWalletBalancePaise - executedOrder.totalValuePaise,
    );

    // 7. Return to the dashboard.
    await tester.tap(find.text('Back to dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to TradePro'), findsOneWidget);

    // 8. Open Holdings.
    await tester.tap(find.text('My Holdings'));
    await tester.pumpAndSettle();

    // 9. The purchased stock should now appear in Holdings.
    expect(find.text('My Holdings'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('Positions (1)'), findsOneWidget);
  });
}

class _FakePortfolioRepository implements PortfolioRepository {
  PortfolioEntity _portfolio;

  final List<OrderEntity> orders = [];

  final StreamController<PortfolioEntity> _controller =
      StreamController<PortfolioEntity>.broadcast();

  _FakePortfolioRepository(this._portfolio);

  @override
  Future<PortfolioEntity> getPortfolio() async {
    return _portfolio;
  }

  @override
  Stream<PortfolioEntity> watchPortfolio() async* {
    yield _portfolio;
    yield* _controller.stream;
  }

  @override
  Future<List<OrderEntity>> getOrderHistory() async {
    return List<OrderEntity>.unmodifiable(orders);
  }

  @override
  Future<void> commitOrder({
    required PortfolioEntity portfolio,
    required OrderEntity order,
  }) async {
    _portfolio = portfolio;
    orders.add(order);
    _controller.add(_portfolio);
  }

  Future<void> dispose() => _controller.close();
}
