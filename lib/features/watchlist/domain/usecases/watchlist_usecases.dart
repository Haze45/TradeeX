import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/domain/repositories/watchlist_repository.dart';

class GetWatchlists {
  final WatchlistRepository repository;

  const GetWatchlists(this.repository);

  Future<List<WatchlistEntity>> call() {
    return repository.getWatchlists();
  }
}

class CreateWatchlist {
  final WatchlistRepository repository;

  const CreateWatchlist(this.repository);

  Future<void> call({
    required String id,
    required String name,
    required DateTime createdAt,
  }) async {
    final normalizedName = name.trim();

    if (id.trim().isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist ID cannot be empty.',
      );
    }

    if (normalizedName.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNameRequired,
        message: 'Watchlist name cannot be empty.',
      );
    }

    final watchlists = await repository.getWatchlists();

    final duplicate = watchlists.any(
      (watchlist) =>
          watchlist.name.toLowerCase() == normalizedName.toLowerCase(),
    );

    if (duplicate) {
      throw const DomainException(
        code: DomainErrorCode.watchlistAlreadyExists,
        message: 'A watchlist with this name already exists.',
      );
    }

    await repository.createWatchlist(
      WatchlistEntity(
        id: id,
        name: normalizedName,
        stockSymbols: const [],
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    );
  }
}

class RenameWatchlist {
  final WatchlistRepository repository;

  const RenameWatchlist(this.repository);

  Future<void> call({required String id, required String newName}) async {
    final normalizedName = newName.trim();

    if (normalizedName.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNameRequired,
        message: 'Watchlist name cannot be empty.',
      );
    }

    final watchlists = await repository.getWatchlists();

    final matching = watchlists.where((item) => item.id == id);

    if (matching.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist not found.',
      );
    }

    final duplicate = watchlists.any(
      (watchlist) =>
          watchlist.id != id &&
          watchlist.name.toLowerCase() == normalizedName.toLowerCase(),
    );

    if (duplicate) {
      throw const DomainException(
        code: DomainErrorCode.watchlistAlreadyExists,
        message: 'A watchlist with this name already exists.',
      );
    }

    await repository.renameWatchlist(id: id, newName: normalizedName);
  }
}

class DeleteWatchlist {
  final WatchlistRepository repository;

  const DeleteWatchlist(this.repository);

  Future<void> call(String id) async {
    final watchlists = await repository.getWatchlists();

    final exists = watchlists.any((item) => item.id == id);

    if (!exists) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist not found.',
      );
    }

    await repository.deleteWatchlist(id);
  }
}

class AddStockToWatchlist {
  final WatchlistRepository repository;
  final MarketRepository marketRepository;

  const AddStockToWatchlist({
    required this.repository,
    required this.marketRepository,
  });

  Future<void> call({
    required String watchlistId,
    required String symbol,
  }) async {
    final stocks = marketRepository.getAvailableStocks();

    final stockExists = stocks.any((stock) => stock.symbol == symbol);

    if (!stockExists) {
      throw const DomainException(
        code: DomainErrorCode.invalidSymbol,
        message: 'This stock is not available.',
      );
    }

    final watchlists = await repository.getWatchlists();

    final matching = watchlists.where((item) => item.id == watchlistId);

    if (matching.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist not found.',
      );
    }

    if (matching.first.containsStock(symbol)) {
      throw const DomainException(
        code: DomainErrorCode.duplicateStock,
        message: 'This stock is already in the watchlist.',
      );
    }

    await repository.addStock(watchlistId: watchlistId, symbol: symbol);
  }
}

class RemoveStockFromWatchlist {
  final WatchlistRepository repository;

  const RemoveStockFromWatchlist(this.repository);

  Future<void> call({
    required String watchlistId,
    required String symbol,
  }) async {
    final watchlists = await repository.getWatchlists();

    final matching = watchlists.where((item) => item.id == watchlistId);

    if (matching.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist not found.',
      );
    }

    if (!matching.first.containsStock(symbol)) {
      throw const DomainException(
        code: DomainErrorCode.invalidSymbol,
        message: 'This stock is not in the watchlist.',
      );
    }

    await repository.removeStock(watchlistId: watchlistId, symbol: symbol);
  }
}

class ReorderWatchlistStocks {
  final WatchlistRepository repository;

  const ReorderWatchlistStocks(this.repository);

  Future<void> call({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    final watchlists = await repository.getWatchlists();

    final matching = watchlists.where((item) => item.id == watchlistId);

    if (matching.isEmpty) {
      throw const DomainException(
        code: DomainErrorCode.watchlistNotFound,
        message: 'Watchlist not found.',
      );
    }

    final length = matching.first.stockSymbols.length;

    if (oldIndex < 0 ||
        oldIndex >= length ||
        newIndex < 0 ||
        newIndex > length) {
      throw const DomainException(
        code: DomainErrorCode.invalidReorderIndex,
        message: 'Invalid stock reorder position.',
      );
    }

    final destinationIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;

    if (destinationIndex < 0 || destinationIndex >= length) {
      throw const DomainException(
        code: DomainErrorCode.invalidReorderIndex,
        message: 'Invalid stock reorder destination.',
      );
    }

    if (oldIndex == destinationIndex) return;

    await repository.reorderStocks(
      watchlistId: watchlistId,
      oldIndex: oldIndex,
      newIndex: destinationIndex,
    );
  }
}
