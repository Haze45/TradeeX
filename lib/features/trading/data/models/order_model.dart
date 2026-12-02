import 'package:trade_x/core/constants/stock_constants.dart';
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
    final model = OrderModel(
      id: entity.id,
      symbol: entity.symbol,
      side: entity.side.name,
      quantity: entity.quantity,
      executionPricePaise: entity.executionPricePaise,
      totalValuePaise: entity.totalValuePaise,
      executedAt: entity.executedAt,
    );

    model.validate();
    return model;
  }

  factory OrderModel.fromMap(Map<dynamic, dynamic> map) {
    final side = map['side'] as String;

    if (side != OrderSide.buy.name && side != OrderSide.sell.name) {
      throw const FormatException('Invalid order side.');
    }

    final model = OrderModel(
      id: map['id'] as String,
      symbol: map['symbol'] as String,
      side: side,
      quantity: map['quantity'] as int,
      executionPricePaise: map['executionPricePaise'] as int,
      totalValuePaise: map['totalValuePaise'] as int,
      executedAt: DateTime.parse(map['executedAt'] as String),
    );

    model.validate();
    return model;
  }

  void validate() {
    if (id.trim().isEmpty) {
      throw const FormatException('Order ID cannot be empty.');
    }

    if (side != OrderSide.buy.name && side != OrderSide.sell.name) {
      throw const FormatException('Invalid order side.');
    }

    final supportedSymbol = StockConstants.stocks.any(
      (stock) => stock.symbol == symbol,
    );

    if (!supportedSymbol) {
      throw const FormatException('Unsupported stock symbol.');
    }

    if (quantity <= 0) {
      throw const FormatException('Order quantity must be positive.');
    }

    if (executionPricePaise <= 0) {
      throw const FormatException('Execution price must be positive.');
    }

    if (totalValuePaise <= 0) {
      throw const FormatException('Order total must be positive.');
    }

    final expectedTotal =
        BigInt.from(quantity) * BigInt.from(executionPricePaise);

    if (expectedTotal != BigInt.from(totalValuePaise)) {
      throw const FormatException(
        'Order total does not match quantity and execution price.',
      );
    }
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
