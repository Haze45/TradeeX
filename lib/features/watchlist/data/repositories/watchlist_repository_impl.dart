import 'package:trade_x/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trade_x/features/watchlist/data/models/watchlist_model.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/domain/repositories/watchlist_repository.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  final WatchlistLocalDataSource dataSource;

  WatchlistRepositoryImpl(this.dataSource);

  @override
  Future<List<WatchlistEntity>> getWatchlists() async {
    final models = await dataSource.getAll();
    return models.map((model) => model.toEntity()).toList(growable: false);
  }

  @override
  Future<void> createWatchlist(WatchlistEntity watchlist) async {
    final existing = await dataSource.getById(watchlist.id);

    if (existing != null) {
      throw StateError('A watchlist with this ID already exists.');
    }

    await dataSource.save(WatchlistModel.fromEntity(watchlist));
  }

  @override
  Future<void> renameWatchlist({
    required String id,
    required String newName,
  }) async {
    final existing = await _requireWatchlist(id);

    final updated = existing.copyWith(
      name: newName.trim(),
      updatedAt: DateTime.now(),
    );

    await dataSource.save(WatchlistModel.fromEntity(updated));
  }

  @override
  Future<void> deleteWatchlist(String id) async {
    final existing = await dataSource.getById(id);

    if (existing == null) {
      throw StateError('Watchlist not found.');
    }

    await dataSource.delete(id);
  }

  @override
  Future<void> addStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final existing = await _requireWatchlist(watchlistId);

    if (existing.containsStock(symbol)) {
      throw StateError('Stock already exists in this watchlist.');
    }

    final updated = existing.copyWith(
      stockSymbols: [...existing.stockSymbols, symbol],
      updatedAt: DateTime.now(),
    );

    await dataSource.save(WatchlistModel.fromEntity(updated));
  }

  @override
  Future<void> removeStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final existing = await _requireWatchlist(watchlistId);

    if (!existing.containsStock(symbol)) {
      throw StateError('Stock is not in this watchlist.');
    }

    final updated = existing.copyWith(
      stockSymbols: existing.stockSymbols
          .where((item) => item != symbol)
          .toList(growable: false),
      updatedAt: DateTime.now(),
    );

    await dataSource.save(WatchlistModel.fromEntity(updated));
  }

  @override
  Future<void> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    final existing = await _requireWatchlist(watchlistId);
    final symbols = List<String>.of(existing.stockSymbols);

    if (oldIndex < 0 ||
        oldIndex >= symbols.length ||
        newIndex < 0 ||
        newIndex >= symbols.length) {
      throw RangeError('Invalid watchlist reorder indexes.');
    }

    final item = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, item);

    final updated = existing.copyWith(
      stockSymbols: symbols,
      updatedAt: DateTime.now(),
    );

    await dataSource.save(WatchlistModel.fromEntity(updated));
  }

  Future<WatchlistEntity> _requireWatchlist(String id) async {
    final model = await dataSource.getById(id);

    if (model == null) {
      throw StateError('Watchlist not found.');
    }

    return model.toEntity();
  }
}
