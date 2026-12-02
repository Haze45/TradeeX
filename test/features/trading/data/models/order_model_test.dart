import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/trading/data/models/order_model.dart';

void main() {
  final validOrder = <String, dynamic>{
    'id': 'order-1',
    'symbol': 'RELIANCE',
    'side': 'buy',
    'quantity': 2,
    'executionPricePaise': 100000,
    'totalValuePaise': 200000,
    'executedAt': '2026-01-01T10:00:00.000Z',
  };

  test('parses a valid order', () {
    final order = OrderModel.fromMap(validOrder);

    expect(order.id, 'order-1');
    expect(order.symbol, 'RELIANCE');
    expect(order.quantity, 2);
    expect(order.totalValuePaise, 200000);
  });

  test('rejects an empty order ID', () {
    final map = {...validOrder, 'id': '  '};

    expect(() => OrderModel.fromMap(map), throwsFormatException);
  });

  test('rejects an unsupported stock symbol', () {
    final map = {...validOrder, 'symbol': 'UNKNOWN'};

    expect(() => OrderModel.fromMap(map), throwsFormatException);
  });

  test('rejects zero and negative quantities', () {
    for (final quantity in [0, -1]) {
      final map = {...validOrder, 'quantity': quantity};

      expect(() => OrderModel.fromMap(map), throwsFormatException);
    }
  });

  test('rejects non-positive execution prices', () {
    for (final price in [0, -100]) {
      final map = {...validOrder, 'executionPricePaise': price};

      expect(() => OrderModel.fromMap(map), throwsFormatException);
    }
  });

  test('rejects an inconsistent order total', () {
    final map = {...validOrder, 'totalValuePaise': 199999};

    expect(() => OrderModel.fromMap(map), throwsFormatException);
  });

  test('rejects an order total that overflows the integer range', () {
    final map = {
      ...validOrder,
      'quantity': 1000000000000,
      'executionPricePaise': 1000000000000,
      'totalValuePaise': 1000000000000,
    };

    expect(() => OrderModel.fromMap(map), throwsFormatException);
  });

  test('rejects an invalid order side', () {
    final map = {...validOrder, 'side': 'hold'};

    expect(() => OrderModel.fromMap(map), throwsFormatException);
  });
}
