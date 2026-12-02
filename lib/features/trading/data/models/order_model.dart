import 'package:trade_x/features/trading/domain/entities/order_entity.dart';

class OrderModel {
  final String id;
  final String symbol;
  final String side;
  final int quantity;
  final int executionPricePaise;
  final int totalValuePaise;
  final DateTime executedAt;

  const OrderModel({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executionPricePaise,
    required this.totalValuePaise,
    required this.executedAt,
  });

  factory OrderModel.fromEntity(OrderEntity entity) {
    return OrderModel(
      id: entity.id,
      symbol: entity.symbol,
      side: entity.side.name,
      quantity: entity.quantity,
      executionPricePaise: entity.executionPricePaise,
      totalValuePaise: entity.totalValuePaise,
      executedAt: entity.executedAt,
    );
  }

  factory OrderModel.fromMap(Map<dynamic, dynamic> map) {
    final side = map['side'] as String;

    if (side != OrderSide.buy.name && side != OrderSide.sell.name) {
      throw const FormatException('Invalid order side.');
    }

    return OrderModel(
      id: map['id'] as String,
      symbol: map['symbol'] as String,
      side: side,
      quantity: map['quantity'] as int,
      executionPricePaise: map['executionPricePaise'] as int,
      totalValuePaise: map['totalValuePaise'] as int,
      executedAt: DateTime.parse(map['executedAt'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'symbol': symbol,
      'side': side,
      'quantity': quantity,
      'executionPricePaise': executionPricePaise,
      'totalValuePaise': totalValuePaise,
      'executedAt': executedAt.toIso8601String(),
    };
  }

  OrderEntity toEntity() {
    return OrderEntity(
      id: id,
      symbol: symbol,
      side: side == OrderSide.buy.name ? OrderSide.buy : OrderSide.sell,
      quantity: quantity,
      executionPricePaise: executionPricePaise,
      totalValuePaise: totalValuePaise,
      executedAt: executedAt,
    );
  }
}
