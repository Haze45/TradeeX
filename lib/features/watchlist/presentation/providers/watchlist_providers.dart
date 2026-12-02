import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/domain/usecases/watchlist_usecases.dart';
import 'package:uuid/uuid.dart';

final watchlistsProvider =
    AsyncNotifierProvider<WatchlistsController, List<WatchlistEntity>>(
      WatchlistsController.new,
    );

class WatchlistsController extends AsyncNotifier<List<WatchlistEntity>> {
  static const Uuid _uuid = Uuid();

  @override
  Future<List<WatchlistEntity>> build() {
    return ref.watch(watchlistRepositoryProvider).getWatchlists();
  }

  Future<void> createWatchlist(String name) async {
    final repository = ref.read(watchlistRepositoryProvider);

    await _performMutation(() async {
      await CreateWatchlist(repository)
          .call(id: _uuid.v4(), name: name, createdAt: DateTime.now());
    });
  }

  Future<void> renameWatchlist({
    required String id,
    required String newName,
  }) async {
    final repository = ref.read(watchlistRepositoryProvider);

    await _performMutation(() async {
      await RenameWatchlist(repository).call(id: id, newName: newName);
    });
  }

  Future<void> deleteWatchlist(String id) async {
    final repository = ref.read(watchlistRepositoryProvider);

    await _performMutation(() async {
      await DeleteWatchlist(repository).call(id);
    });
  }

  Future<void> addStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final repository = ref.read(watchlistRepositoryProvider);
    final marketRepository = ref.read(marketRepositoryProvider);

    await _performMutation(() async {
      await AddStockToWatchlist(
        repository: repository,
        marketRepository: marketRepository,
      ).call(watchlistId: watchlistId, symbol: symbol);
    });
  }

  Future<void> removeStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final repository = ref.read(watchlistRepositoryProvider);

    await _performMutation(() async {
      await RemoveStockFromWatchlist(repository)
          .call(watchlistId: watchlistId, symbol: symbol);
    });
  }

  Future<void> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    final repository = ref.read(watchlistRepositoryProvider);

    await _performMutation(() async {
      await ReorderWatchlistStocks(
        repository,
      ).call(watchlistId: watchlistId, oldIndex: oldIndex, newIndex: newIndex);
    });
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(watchlistRepositoryProvider).getWatchlists(),
    );
  }

  Future<void> _performMutation(Future<void> Function() operation) async {
    final current = state.asData?.value;

    try {
      await operation();

      final updated = await ref
          .read(watchlistRepositoryProvider)
          .getWatchlists();

      state = AsyncData(updated);
    } catch (error, stackTrace) {
      if (current != null) {
        state = AsyncData(current);
      } else {
        state = AsyncError(error, stackTrace);
      }

      rethrow;
    }
  }
}
