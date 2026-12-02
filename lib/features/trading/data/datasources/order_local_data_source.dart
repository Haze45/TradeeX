import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/features/trading/data/models/order_model.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';

class OrderLocalDataSource {
  final Box<dynamic> box;

  const OrderLocalDataSource(this.box);

  Future<List<OrderEntity>> getAll() async {
    final orders = <OrderEntity>[];

    for (final key in box.keys) {
      final raw = box.get(key);

      if (raw is! Map) continue;

      try {
        orders.add(OrderModel.fromMap(raw).toEntity());
      } catch (_) {
        // Skip malformed records rather than breaking order history.
      }
    }

    orders.sort((a, b) => b.executedAt.compareTo(a.executedAt));

    return orders;
  }

  Future<void> save(OrderEntity order) async {
    await box.put(order.id, OrderModel.fromEntity(order).toMap());
  }

  Future<bool> contains(String orderId) async {
    return box.containsKey(orderId);
  }

  Future<void> delete(String orderId) async {
    await box.delete(orderId);
  }
}
