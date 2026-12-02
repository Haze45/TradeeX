import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> ordersBox;
  late OrderLocalDataSource dataSource;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_order_history_test_',
    );

    Hive.init(temporaryDirectory.path);
    ordersBox = await Hive.openBox<dynamic>('test_orders');

    dataSource = OrderLocalDataSource(ordersBox);
  });

  tearDown(() async {
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  OrderEntity createOrder({
    required String id,
    required DateTime executedAt,
    String symbol = 'RELIANCE',
    OrderSide side = OrderSide.buy,
    int quantity = 2,
    int pricePaise = 100000,
  }) {
    return OrderEntity(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPricePaise: pricePaise,
      totalValuePaise: quantity * pricePaise,
      executedAt: executedAt,
    );
  }

  test('saves and retrieves an order', () async {
    final order = createOrder(
      id: 'order-1',
      executedAt: DateTime.utc(2026, 1, 1, 10),
    );

    await dataSource.save(order);

    final history = await dataSource.getAll();

    expect(history, hasLength(1));
    expect(history.single.id, 'order-1');
    expect(history.single.symbol, 'RELIANCE');
    expect(history.single.quantity, 2);
    expect(history.single.side, OrderSide.buy);
  });

  test('returns orders newest-first', () async {
    await dataSource.save(
      createOrder(id: 'oldest', executedAt: DateTime.utc(2026, 1, 1, 9)),
    );

    await dataSource.save(
      createOrder(id: 'newest', executedAt: DateTime.utc(2026, 1, 1, 12)),
    );

    await dataSource.save(
      createOrder(id: 'middle', executedAt: DateTime.utc(2026, 1, 1, 10)),
    );

    final history = await dataSource.getAll();

    expect(history.map((order) => order.id).toList(), [
      'newest',
      'middle',
      'oldest',
    ]);
  });

  test('skips malformed records and retains valid orders', () async {
    await dataSource.save(
      createOrder(id: 'valid-order', executedAt: DateTime.utc(2026, 1, 1, 10)),
    );

    await ordersBox.put('corrupt-order', {
      'id': 'corrupt-order',
      'symbol': 'RELIANCE',
      'side': 'invalid-side',
      'quantity': 2,
      'executionPricePaise': 100000,
      'totalValuePaise': 200000,
      'executedAt': 'not-a-date',
    });

    await ordersBox.put('non-map-order', 'invalid record');

    final history = await dataSource.getAll();

    expect(history, hasLength(1));
    expect(history.single.id, 'valid-order');
  });

  test('contains returns whether an order ID exists', () async {
    expect(await dataSource.contains('order-1'), isFalse);

    await dataSource.save(
      createOrder(id: 'order-1', executedAt: DateTime.utc(2026, 1, 1)),
    );

    expect(await dataSource.contains('order-1'), isTrue);
  });

  test('deletes an order by ID', () async {
    await dataSource.save(
      createOrder(id: 'order-1', executedAt: DateTime.utc(2026, 1, 1)),
    );

    await dataSource.delete('order-1');

    expect(await dataSource.contains('order-1'), isFalse);
    expect(await dataSource.getAll(), isEmpty);
  });

  test('rejects saving an order with invalid quantity', () async {
    final invalidOrder = createOrder(
      id: 'invalid-order',
      executedAt: DateTime.utc(2026, 1, 1),
      quantity: 0,
    );

    await expectLater(dataSource.save(invalidOrder), throwsFormatException);

    expect(await dataSource.getAll(), isEmpty);
  });
}
