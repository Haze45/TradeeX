import 'dart:async';

import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

class PlaceOrder {
  final PortfolioRepository portfolioRepository;
  final MarketRepository marketRepository;

  // A shared queue ensures that even separately-created PlaceOrder
  // instances cannot execute overlapping portfolio transactions.
  static Future<void> _orderQueue = Future<void>.value();

  static final BigInt _maxInt = BigInt.from(0x7FFFFFFFFFFFFFFF);

  const PlaceOrder({
    required this.portfolioRepository,
    required this.marketRepository,
  });

  Future<T> _withOrderLock<T>(Future<T> Function() action) async {
    final previous = _orderQueue;
    final release = Completer<void>();

    // The queue itself always completes successfully. An order's error
    // is returned only to that order's caller.
    _orderQueue = release.future;

    await previous;

    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  Future<OrderEntity> call({
    required String orderId,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required DateTime executedAt,
  }) {
    return _withOrderLock(
      () => _execute(
        orderId: orderId,
        symbol: symbol,
        side: side,
        quantity: quantity,
        executedAt: executedAt,
      ),
    );
  }

  Future<OrderEntity> _execute({
    required String orderId,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required DateTime executedAt,
  }) async {
    if (orderId.trim().isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.invalidOrder,
        message: 'Order ID cannot be empty.',
      );
    }

    if (quantity <= 0) {
      throw const DomainException(
        code: DomainErrorCode.invalidQuantity,
        message: 'Quantity must be a positive whole number.',
      );
    }

    final stockExists = marketRepository.getAvailableStocks().any(
      (stock) => stock.symbol == symbol,
    );

    if (!stockExists) {
      throw const DomainException(
        code: DomainErrorCode.invalidSymbol,
        message: 'This stock is not available for trading.',
      );
    }

    // Read the latest price only when this order reaches the front
    // of the queue, immediately before portfolio calculations.
    final price = marketRepository.getLatestPrice(symbol);

    if (price == null || price.symbol != symbol || price.lastPricePaise <= 0) {
      throw const DomainException(
        code: DomainErrorCode.priceUnavailable,
        message: 'Current stock price is unavailable.',
      );
    }

    final executionPricePaise = price.lastPricePaise;
    final orderValuePaise = _checkedMultiply(
      executionPricePaise,
      quantity,
      'Order value exceeds the supported limit.',
    );

    // This read happens after the preceding queued order has completed.
    final portfolio = await portfolioRepository.getPortfolio();

    if (portfolio.wallet.balancePaise < 0) {
      throw const DomainException(
        code: DomainErrorCode.invalidPortfolio,
        message: 'Wallet balance is invalid.',
      );
    }

    final newHoldings = List<HoldingEntity>.from(portfolio.holdings);
    final newBalancePaise = _applyOrder(
      side: side,
      quantity: quantity,
      orderValuePaise: orderValuePaise,
      holdings: newHoldings,
      currentBalancePaise: portfolio.wallet.balancePaise,
      symbol: symbol,
    );

    final newPortfolio = PortfolioEntity(
      wallet: portfolio.wallet.copyWith(balancePaise: newBalancePaise),
      holdings: newHoldings,
    );

    final order = OrderEntity(
      id: orderId,
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPricePaise: executionPricePaise,
      totalValuePaise: orderValuePaise,
      executedAt: executedAt,
    );

    await portfolioRepository.commitOrder(
      portfolio: newPortfolio,
      order: order,
    );

    return order;
  }

  int _applyOrder({
    required OrderSide side,
    required int quantity,
    required int orderValuePaise,
    required List<HoldingEntity> holdings,
    required int currentBalancePaise,
    required String symbol,
  }) {
    final matchingIndexes = <int>[];

    for (var i = 0; i < holdings.length; i++) {
      if (holdings[i].symbol == symbol) {
        matchingIndexes.add(i);
      }
    }

    if (matchingIndexes.length > 1) {
      throw const DomainException(
        code: DomainErrorCode.invalidPortfolio,
        message: 'Portfolio contains duplicate holdings for this stock.',
      );
    }

    final holdingIndex = matchingIndexes.isEmpty ? -1 : matchingIndexes.single;

    if (side == OrderSide.buy) {
      if (currentBalancePaise < orderValuePaise) {
        throw const DomainException(
          code: DomainErrorCode.insufficientBalance,
          message: 'Insufficient available balance.',
        );
      }

      final updatedBalance = currentBalancePaise - orderValuePaise;

      if (holdingIndex == -1) {
        holdings.add(
          HoldingEntity(
            symbol: symbol,
            quantity: quantity,
            totalInvestedPaise: orderValuePaise,
          ),
        );
      } else {
        final existing = holdings[holdingIndex];
        _validateHolding(existing);

        final updatedQuantity = _checkedAdd(
          existing.quantity,
          quantity,
          'Holding quantity exceeds the supported limit.',
        );

        final updatedCost = _checkedAdd(
          existing.totalInvestedPaise,
          orderValuePaise,
          'Holding cost exceeds the supported limit.',
        );

        holdings[holdingIndex] = existing.copyWith(
          quantity: updatedQuantity,
          totalInvestedPaise: updatedCost,
        );
      }

      return updatedBalance;
    }

    if (holdingIndex == -1) {
      throw const DomainException(
        code: DomainErrorCode.insufficientHoldings,
        message: 'You do not hold this stock.',
      );
    }

    final existing = holdings[holdingIndex];
    _validateHolding(existing);

    if (existing.quantity < quantity) {
      throw const DomainException(
        code: DomainErrorCode.insufficientHoldings,
        message: 'Insufficient quantity available to sell.',
      );
    }

    final soldCostBasis = quantity == existing.quantity
        ? existing.totalInvestedPaise
        : _calculateSoldCostBasis(
            totalCostPaise: existing.totalInvestedPaise,
            totalQuantity: existing.quantity,
            soldQuantity: quantity,
          );

    final remainingQuantity = existing.quantity - quantity;
    final remainingCost = existing.totalInvestedPaise - soldCostBasis;

    if (remainingQuantity == 0) {
      holdings.removeAt(holdingIndex);
    } else {
      holdings[holdingIndex] = existing.copyWith(
        quantity: remainingQuantity,
        totalInvestedPaise: remainingCost,
      );
    }

    return _checkedAdd(
      currentBalancePaise,
      orderValuePaise,
      'Wallet balance exceeds the supported limit.',
    );
  }

  void _validateHolding(HoldingEntity holding) {
    if (holding.quantity <= 0 || holding.totalInvestedPaise < 0) {
      throw const DomainException(
        code: DomainErrorCode.invalidPortfolio,
        message: 'Portfolio contains an invalid holding.',
      );
    }
  }

  int _calculateSoldCostBasis({
    required int totalCostPaise,
    required int totalQuantity,
    required int soldQuantity,
  }) {
    if (totalQuantity <= 0 ||
        soldQuantity <= 0 ||
        soldQuantity > totalQuantity ||
        totalCostPaise < 0) {
      throw const DomainException(
        code: DomainErrorCode.invalidPortfolio,
        message: 'Cannot calculate cost basis for this holding.',
      );
    }

    final numerator = BigInt.from(totalCostPaise) * BigInt.from(soldQuantity);
    final denominator = BigInt.from(totalQuantity);

    final quotient = numerator ~/ denominator;
    final remainder = numerator % denominator;

    final rounded = remainder * BigInt.two >= denominator
        ? quotient + BigInt.one
        : quotient;

    return _toSafeInt(
      rounded,
      'Calculated cost basis exceeds the supported limit.',
    );
  }

  int _checkedMultiply(int a, int b, String message) {
    return _toSafeInt(BigInt.from(a) * BigInt.from(b), message);
  }

  int _checkedAdd(int a, int b, String message) {
    return _toSafeInt(BigInt.from(a) + BigInt.from(b), message);
  }

  int _toSafeInt(BigInt value, String message) {
    if (value < BigInt.zero || value > _maxInt) {
      throw DomainException(
        code: DomainErrorCode.orderValueOverflow,
        message: message,
      );
    }

    return value.toInt();
  }
}
