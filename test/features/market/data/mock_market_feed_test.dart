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

    test(
      'preserves configured rate and latest prices after stop and restart',
      () async {
        feed = MockMarketFeed(ticksPerSecondPerStock: 5);

        feed.start();

        expect(feed.isRunning, isTrue);
        expect(feed.ticksPerSecondPerStock, 5);

        await Future<void>.delayed(const Duration(milliseconds: 250));

        feed.stop();

        expect(feed.isRunning, isFalse);

        final pricesBeforeRestart = feed.latestPrices;

        expect(feed.ticksPerSecondPerStock, 5);

        feed.start();

        expect(feed.isRunning, isTrue);
        expect(feed.ticksPerSecondPerStock, 5);
        expect(feed.latestPrices, equals(pricesBeforeRestart));

        feed.stop();
      },
    );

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

      await Future<void>.delayed(Duration.zero);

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
      expect(feed.ticksPerSecondPerStock, 1);

      feed.setTicksPerSecondPerStock(5);

      expect(feed.ticksPerSecondPerStock, 5);
      expect(feed.isRunning, isTrue);
    });

    test(
      'changing a running feed from 1 to 5 ticks applies the new cadence',
      () async {
        feed = MockMarketFeed(ticksPerSecondPerStock: 1);

        final updateCounts = <String, int>{
          for (final stock in StockConstants.stocks) stock.symbol: 0,
        };

        var shouldCountTicks = false;

        final subscription = feed.watchAllPrices().listen((price) {
          if (shouldCountTicks) {
            updateCounts[price.symbol] = (updateCounts[price.symbol] ?? 0) + 1;
          }
        });

        // Allow the initial snapshot to arrive before starting the timer.
        await Future<void>.delayed(Duration.zero);

        feed.start();

        expect(feed.isRunning, isTrue);

        // Change the rate while the original timer is running.
        await Future<void>.delayed(const Duration(milliseconds: 100));

        updateCounts.updateAll((symbol, count) => 0);
        shouldCountTicks = true;

        feed.setTicksPerSecondPerStock(5);

        expect(feed.ticksPerSecondPerStock, 5);
        expect(feed.isRunning, isTrue);

        // At 5 ticks/sec, each stock should update at least 5 times
        // during this 1.25-second observation window.
        await Future<void>.delayed(const Duration(milliseconds: 1250));

        shouldCountTicks = false;

        await subscription.cancel();

        for (final stock in StockConstants.stocks) {
          expect(
            updateCounts[stock.symbol],
            greaterThanOrEqualTo(5),
            reason:
                '${stock.symbol} did not reach 5 updates after changing '
                'the running feed rate.',
          );
        }

        final totalUpdates = updateCounts.values.fold<int>(
          0,
          (total, count) => total + count,
        );

        expect(
          totalUpdates,
          greaterThanOrEqualTo(50),
          reason: 'Expected at least 50 total stock updates in stress mode.',
        );
      },
    );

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

      await Future<void>.delayed(Duration.zero);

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

      await Future<void>.delayed(Duration.zero);

      feed.start();

      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(latestPriceMatched, isTrue);

      await subscription.cancel();
    });
  });
}
