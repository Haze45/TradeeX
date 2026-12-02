import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';

void main() {
  group('MockMarketFeed', () {
    late MockMarketFeed feed;

    tearDown(() async {
      await feed.dispose();
    });

    test('initializes prices for all 10 supported stocks', () {
      feed = MockMarketFeed();

      expect(
        feed.latestPrices.keys.toSet(),
        StockConstants.stocks.map((stock) => stock.symbol).toSet(),
      );

      for (final price in feed.latestPrices.values) {
        expect(price.lastPricePaise, greaterThan(0));
      }
    });

    test('emits an initial snapshot for every stock', () async {
      feed = MockMarketFeed();

      final receivedSymbols = <String>{};

      final subscription = feed.watchAllPrices().listen((price) {
        receivedSymbols.add(price.symbol);
      });

      await Future<void>.delayed(Duration.zero);

      expect(
        receivedSymbols,
        StockConstants.stocks.map((stock) => stock.symbol).toSet(),
      );

      await subscription.cancel();
    });

    test('stress mode emits at least 5 updates per stock per second', () async {
      feed = MockMarketFeed(ticksPerSecondPerStock: 5);

      final updateCounts = <String, int>{
        for (final stock in StockConstants.stocks) stock.symbol: 0,
      };

      final startedAt = DateTime.now();

      final subscription = feed.watchAllPrices().listen((price) {
        // Ignore the initial snapshot and count only live feed ticks.
        if (price.updatedAt.isAfter(startedAt)) {
          updateCounts[price.symbol] = (updateCounts[price.symbol] ?? 0) + 1;
        }
      });

      feed.start();

      await Future<void>.delayed(const Duration(milliseconds: 1300));

      await subscription.cancel();

      expect(updateCounts.length, 10);

      for (final stock in StockConstants.stocks) {
        expect(
          updateCounts[stock.symbol],
          greaterThanOrEqualTo(5),
          reason: '${stock.symbol} did not receive enough live updates.',
        );
      }

      final totalUpdates = updateCounts.values.fold<int>(
        0,
        (total, count) => total + count,
      );

      expect(totalUpdates, greaterThanOrEqualTo(50));
    });

    test('changing tick rate restarts the running feed', () async {
      feed = MockMarketFeed(ticksPerSecondPerStock: 1);

      feed.start();
      expect(feed.isRunning, isTrue);

      feed.setTicksPerSecondPerStock(5);

      expect(feed.ticksPerSecondPerStock, 5);
      expect(feed.isRunning, isTrue);
    });

    test('rejects tick rates outside the supported range', () {
      feed = MockMarketFeed();

      expect(() => feed.setTicksPerSecondPerStock(0), throwsRangeError);

      expect(() => feed.setTicksPerSecondPerStock(21), throwsRangeError);
    });

    test('stop prevents further price updates', () async {
      feed = MockMarketFeed(ticksPerSecondPerStock: 20);

      var receivedTicks = 0;

      final subscription = feed.watchAllPrices().listen((_) {
        receivedTicks++;
      });

      feed.start();

      await Future<void>.delayed(const Duration(milliseconds: 150));

      feed.stop();

      final countWhenStopped = receivedTicks;

      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(receivedTicks, countWhenStopped);
      expect(feed.isRunning, isFalse);

      await subscription.cancel();
    });

    test('unknown symbols return a stream error', () async {
      feed = MockMarketFeed();

      await expectLater(
        feed.watchPrice('UNKNOWN'),
        emitsError(isA<ArgumentError>()),
      );
    });

    test('latest price is updated before listeners receive the tick', () async {
      feed = MockMarketFeed(ticksPerSecondPerStock: 5);

      var latestPriceMatched = false;

      final subscription = feed.watchPrice('RELIANCE').listen((price) {
        final latest = feed.getLatestPrice('RELIANCE');

        if (latest != null &&
            latest.lastPricePaise == price.lastPricePaise &&
            latest.updatedAt == price.updatedAt) {
          latestPriceMatched = true;
        }
      });

      feed.start();

      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(latestPriceMatched, isTrue);

      await subscription.cancel();
    });
  });
}
