import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';

class WatchlistModel {
  final String id;
  final String name;
  final List<String> stockSymbols;
  final DateTime createdAt;
  final DateTime updatedAt;

  const WatchlistModel({
    required this.id,
    required this.name,
    required this.stockSymbols,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WatchlistModel.fromEntity(WatchlistEntity entity) {
    return WatchlistModel(
      id: entity.id,
      name: entity.name,
      stockSymbols: List<String>.of(entity.stockSymbols),
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory WatchlistModel.fromMap(Map<dynamic, dynamic> map) {
    return WatchlistModel(
      id: map['id'] as String,
      name: map['name'] as String,
      stockSymbols: (map['stockSymbols'] as List<dynamic>)
          .map((value) => value as String)
          .toList(growable: false),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  factory WatchlistModel.fromEntityMap(Map<String, dynamic> map) {
    return WatchlistModel.fromMap(map);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'stockSymbols': List<String>.of(stockSymbols),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  WatchlistEntity toEntity() {
    return WatchlistEntity(
      id: id,
      name: name,
      stockSymbols: stockSymbols,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
