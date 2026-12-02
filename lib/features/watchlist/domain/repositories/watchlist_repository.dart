import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';

abstract interface class WatchlistRepository {
  Future<List<WatchlistEntity>> getWatchlists();

  Future<void> createWatchlist(WatchlistEntity watchlist);

  Future<void> renameWatchlist({required String id, required String newName});

  Future<void> deleteWatchlist(String id);

  Future<void> addStock({required String watchlistId, required String symbol});

  Future<void> removeStock({
    required String watchlistId,
    required String symbol,
  });

  Future<void> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  });
}
