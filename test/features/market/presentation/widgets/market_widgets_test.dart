import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/market/presentation/views/market_view.dart';
import 'package:trade_x/features/market/presentation/widgets/market_stock_row.dart';

void main() {
  late MockMarketFeed feed;
  late MarketRepositoryImpl repository;

  setUp(() {
    feed = MockMarketFeed();
    repository = MarketRepositoryImpl(feed);
  });

  tearDown(() async {
    await repository.dispose();
  });

  Widget buildTestApp(Widget child) {
    return ProviderScope(
      overrides: [marketRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  group('MarketStockRow', () {
    testWidgets('renders symbol and company name', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          MarketStockRow(
            symbol: 'RELIANCE',
            companyName: 'Reliance Industries',
            onTap: () {},
          ),
        ),
      );

      await tester.pump();

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('Reliance Industries'), findsOneWidget);
    });

    testWidgets('shows the initial live price snapshot', (tester) async {
      final initialPrice = feed.getLatestPrice('RELIANCE')!;

      await tester.pumpWidget(
        buildTestApp(
          MarketStockRow(
            symbol: 'RELIANCE',
            companyName: 'Reliance Industries',
            onTap: () {},
          ),
        ),
      );

      await tester.pump();

      expect(
        find.text(MoneyFormatter.formatPaise(initialPrice.lastPricePaise)),
        findsOneWidget,
      );
    });

    testWidgets('invokes callback when tapped', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        buildTestApp(
          MarketStockRow(
            symbol: 'TCS',
            companyName: 'Tata Consultancy Services',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('TCS'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('shows unavailable state for unsupported symbols', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          MarketStockRow(
            symbol: 'UNKNOWN',
            companyName: 'Unknown Stock',
            onTap: () {},
          ),
        ),
      );

      await tester.pump();

      expect(find.text('UNKNOWN'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
    });
  });

  group('MarketView', () {
    testWidgets('shows market header and feed speed controls', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [marketRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MarketView(),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Market'), findsOneWidget);
      expect(find.text('Live market'), findsOneWidget);
      expect(find.text('10 supported stocks · Mock live feed'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Feed speed'), findsOneWidget);
      expect(find.text('Normal · 1x'), findsOneWidget);
      expect(find.text('Stress · 5x'), findsOneWidget);
    });

    testWidgets('renders all 10 supported stocks in the market list', (
      tester,
    ) async {
      // Make the viewport tall enough to build all list rows.
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [marketRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MarketView(),
          ),
        ),
      );

      await tester.pump();

      expect(StockConstants.stocks, hasLength(10));

      for (final stock in StockConstants.stocks) {
        expect(find.text(stock.symbol), findsOneWidget);
        expect(find.text(stock.companyName), findsOneWidget);
      }

      expect(find.byType(MarketStockRow), findsNWidgets(10));
    });
  });

  group('FeedRateControl', () {
    testWidgets('starts with the repository tick rate', (tester) async {
      await tester.pumpWidget(buildTestApp(const FeedRateControl()));

      await tester.pump();

      expect(
        find.text(
          '${repository.ticksPerSecondPerStock} '
          'tick${repository.ticksPerSecondPerStock == 1 ? '' : 's'}/sec/stock',
        ),
        findsOneWidget,
      );
    });

    testWidgets('stress button changes the shared feed rate to 5', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(const FeedRateControl()));

      await tester.tap(find.text('Stress · 5x'));
      await tester.pump();

      expect(repository.ticksPerSecondPerStock, 5);
      expect(find.text('5 ticks/sec/stock'), findsOneWidget);
    });

    testWidgets('normal button restores the feed rate to 1', (tester) async {
      repository.setTicksPerSecondPerStock(5);

      await tester.pumpWidget(buildTestApp(const FeedRateControl()));

      await tester.tap(find.text('Normal · 1x'));
      await tester.pump();

      expect(repository.ticksPerSecondPerStock, 1);
      expect(find.text('1 tick/sec/stock'), findsOneWidget);
    });
  });

  group('Market price stream', () {
    test('provides an initial snapshot for every supported stock', () async {
      final prices = await repository.watchAllPrices().take(10).toList();

      expect(prices, hasLength(10));

      for (final stock in StockConstants.stocks) {
        expect(prices.any((price) => price.symbol == stock.symbol), isTrue);
      }
    });

    test('provides the current snapshot to a new stock subscriber', () async {
      final expected = repository.getLatestPrice('TCS');

      expect(expected, isNotNull);

      final received = await repository.watchPrice('TCS').first;

      expect(received.symbol, 'TCS');
      expect(received.lastPricePaise, expected!.lastPricePaise);
    });

    test('does not mix snapshots between different stock symbols', () async {
      final reliance = await repository.watchPrice('RELIANCE').first;
      final tcs = await repository.watchPrice('TCS').first;

      expect(reliance.symbol, 'RELIANCE');
      expect(tcs.symbol, 'TCS');
      expect(reliance.symbol, isNot(tcs.symbol));
    });
  });
}
