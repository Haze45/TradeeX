import 'dart:async';
import 'dart:math';

import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';

class MockMarketFeed {
  static const int minTicksPerSecond = 1;
  static const int maxTicksPerSecond = 20;

  final Random _random;

  final Map<String, MarketPriceEntity> _latestPrices = {};

  final Map<String, StreamController<MarketPriceEntity>> _stockControllers = {};

  final StreamController<MarketPriceEntity> _allPricesController =
      StreamController<MarketPriceEntity>.broadcast(sync: true);

  Timer? _timer;

  int _ticksPerSecondPerStock;

  bool _disposed = false;

  MockMarketFeed({
    int ticksPerSecondPerStock = AppConstants.normalTicksPerSecondPerStock,
    Random? random,
  }) : _random = random ?? Random(),
       _ticksPerSecondPerStock = ticksPerSecondPerStock {
    _validateTickRate(ticksPerSecondPerStock);
    _initializePrices();
  }

  int get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  bool get isRunning => _timer?.isActive ?? false;

  Map<String, MarketPriceEntity> get latestPrices =>
      Map.unmodifiable(_latestPrices);

  void _initializePrices() {
    final now = DateTime.now();

    for (final stock in StockConstants.stocks) {
      if (stock.startingPricePaise <= 0) {
        throw StateError(
          'Starting price for ${stock.symbol} must be positive.',
        );
      }

      final initialPrice = MarketPriceEntity(
        symbol: stock.symbol,
        lastPricePaise: stock.startingPricePaise,
        previousClosePaise: stock.startingPricePaise,
        previousTickPricePaise: stock.startingPricePaise,
        updatedAt: now,
      );

      _latestPrices[stock.symbol] = initialPrice;

      _stockControllers[stock.symbol] =
          StreamController<MarketPriceEntity>.broadcast(sync: true);
    }
  }

  void start() {
    _ensureNotDisposed();

    if (isRunning) return;

    final intervalMicroseconds =
        Duration.microsecondsPerSecond ~/ _ticksPerSecondPerStock;

    _timer = Timer.periodic(
      Duration(microseconds: intervalMicroseconds),
      (_) => _emitPriceBatch(),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Changes the tick rate while the app is running.
  ///
  /// Each pulse updates all 10 stocks. Therefore:
  /// 1 tick/second = 10 updates/second overall.
  /// 5 ticks/second = 50 updates/second overall.
  void setTicksPerSecondPerStock(int ticksPerSecond) {
    _ensureNotDisposed();
    _validateTickRate(ticksPerSecond);

    if (_ticksPerSecondPerStock == ticksPerSecond) return;

    final shouldRestart = isRunning;

    stop();
    _ticksPerSecondPerStock = ticksPerSecond;

    if (shouldRestart) {
      start();
    }
  }

  Stream<MarketPriceEntity> watchPrice(String symbol) {
    _ensureNotDisposed();

    final controller = _stockControllers[symbol];

    if (controller == null) {
      return Stream<MarketPriceEntity>.error(
        ArgumentError.value(symbol, 'symbol', 'Unsupported stock symbol.'),
      );
    }

    return Stream<MarketPriceEntity>.multi((output) {
      // Subscribe first, then send the latest snapshot. No asynchronous
      // gap exists here, so a timer callback cannot be missed between them.
      final subscription = controller.stream.listen(
        output.add,
        onError: output.addError,
        onDone: output.close,
      );

      final latest = _latestPrices[symbol];

      if (latest != null) {
        output.add(latest);
      }

      output.onCancel = subscription.cancel;
    });
  }

  Stream<MarketPriceEntity> watchAllPrices() {
    _ensureNotDisposed();

    return Stream<MarketPriceEntity>.multi((output) {
      final subscription = _allPricesController.stream.listen(
        output.add,
        onError: output.addError,
        onDone: output.close,
      );

      // Emit all current prices when a screen subscribes.
      for (final price in _latestPrices.values) {
        output.add(price);
      }

      output.onCancel = subscription.cancel;
    });
  }

  MarketPriceEntity? getLatestPrice(String symbol) {
    return _latestPrices[symbol];
  }

  void _emitPriceBatch() {
    if (_disposed) return;

    final now = DateTime.now();

    // Exactly one update per stock per timer pulse.
    for (final stock in StockConstants.stocks) {
      final previous = _latestPrices[stock.symbol];

      if (previous == null) continue;

      final nextPrice = _generateNextPrice(
        currentPricePaise: previous.lastPricePaise,
        previousClosePaise: previous.previousClosePaise,
      );

      final updated = MarketPriceEntity(
        symbol: stock.symbol,
        lastPricePaise: nextPrice,
        previousClosePaise: previous.previousClosePaise,
        previousTickPricePaise: previous.lastPricePaise,
        updatedAt: now,
      );

      // Update the single source of truth before notifying subscribers.
      _latestPrices[stock.symbol] = updated;

      _stockControllers[stock.symbol]?.add(updated);
      _allPricesController.add(updated);
    }
  }

  int _generateNextPrice({
    required int currentPricePaise,
    required int previousClosePaise,
  }) {
    // Random walk step: approximately 0.005% of current price,
    // with at least a one-paise movement.
    final maxStep = max(1, currentPricePaise ~/ 20000);

    var movement = _random.nextInt(maxStep * 2 + 1) - maxStep;

    // Force an actual price movement so each tick can show a direction.
    if (movement == 0) {
      movement = _random.nextBool() ? 1 : -1;
    }

    final maximumDailyMove = max(1, previousClosePaise * 8 ~/ 100);

    final lowerLimit = max(1, previousClosePaise - maximumDailyMove);

    final upperLimit = previousClosePaise + maximumDailyMove;

    var nextPrice = (currentPricePaise + movement)
        .clamp(lowerLimit, upperLimit)
        .toInt();

    // If a boundary prevented the movement, move inward instead.
    if (nextPrice == currentPricePaise) {
      nextPrice = currentPricePaise == upperLimit
          ? currentPricePaise - 1
          : currentPricePaise + 1;
    }

    return nextPrice;
  }

  void _validateTickRate(int ticksPerSecond) {
    if (ticksPerSecond < minTicksPerSecond ||
        ticksPerSecond > maxTicksPerSecond) {
      throw RangeError.range(
        ticksPerSecond,
        minTicksPerSecond,
        maxTicksPerSecond,
        'ticksPerSecondPerStock',
      );
    }
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('MockMarketFeed has already been disposed.');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;
    stop();

    for (final controller in _stockControllers.values) {
      await controller.close();
    }

    await _allPricesController.close();
  }
}
