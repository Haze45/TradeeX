import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trade_x/features/watchlist/presentation/providers/watchlist_providers.dart';

void main() {
  late _FakeWatchlistRepository repository;
  late MarketRepositoryImpl marketRepository;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeWatchlistRepository();
    marketRepository = MarketRepositoryImpl(MockMarketFeed());

    container = ProviderContainer(
      overrides: [
        watchlistRepositoryProvider.overrideWithValue(repository),
        marketRepositoryProvider.overrideWithValue(marketRepository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await marketRepository.dispose();
  });

  Future<void> loadController() async {
    await container.read(watchlistsProvider.future);
  }

  List<WatchlistEntity> currentWatchlists() {
    return container.read(watchlistsProvider).requireValue;
  }

  group('WatchlistsController', () {
    test('loads watchlists from the repository', () async {
      repository.watchlists = [
        _watchlist(id: 'one', name: 'Long Term'),
        _watchlist(id: 'two', name: 'Short Term'),
      ];

      await loadController();

      final watchlists = currentWatchlists();

      expect(watchlists, hasLength(2));
      expect(watchlists[0].name, 'Long Term');
      expect(watchlists[1].name, 'Short Term');
    });

    test('creates a watchlist and updates provider state', () async {
      await loadController();

      await container
          .read(watchlistsProvider.notifier)
          .createWatchlist('My Portfolio');

      final watchlists = currentWatchlists();

      expect(watchlists, hasLength(1));
      expect(watchlists.single.name, 'My Portfolio');
      expect(watchlists.single.id, isNotEmpty);
      expect(watchlists.single.stockSymbols, isEmpty);
    });

    test('renames a watchlist and retains its stock list', () async {
      repository.watchlists = [
        _watchlist(id: 'one', name: 'Old Name', symbols: ['RELIANCE', 'TCS']),
      ];

      await loadController();

      await container
          .read(watchlistsProvider.notifier)
          .renameWatchlist(id: 'one', newName: 'New Name');

      final watchlist = currentWatchlists().single;

      expect(watchlist.name, 'New Name');
      expect(watchlist.stockSymbols, ['RELIANCE', 'TCS']);
    });

    test('deletes a watchlist and updates provider state', () async {
      repository.watchlists = [
        _watchlist(id: 'one', name: 'First'),
        _watchlist(id: 'two', name: 'Second'),
      ];

      await loadController();

      await container.read(watchlistsProvider.notifier).deleteWatchlist('one');

      final watchlists = currentWatchlists();

      expect(watchlists, hasLength(1));
      expect(watchlists.single.id, 'two');
    });

    test('adds a supported stock to a watchlist', () async {
      repository.watchlists = [_watchlist(id: 'one', name: 'My Stocks')];

      await loadController();

      await container
          .read(watchlistsProvider.notifier)
          .addStock(watchlistId: 'one', symbol: 'RELIANCE');

      expect(currentWatchlists().single.stockSymbols, ['RELIANCE']);
    });

    test('removes a stock from a watchlist', () async {
      repository.watchlists = [
        _watchlist(id: 'one', name: 'My Stocks', symbols: ['RELIANCE', 'TCS']),
      ];

      await loadController();

      await container
          .read(watchlistsProvider.notifier)
          .removeStock(watchlistId: 'one', symbol: 'RELIANCE');

      expect(currentWatchlists().single.stockSymbols, ['TCS']);
    });

    test('reorders stocks and updates provider state', () async {
      repository.watchlists = [
        _watchlist(
          id: 'one',
          name: 'My Stocks',
          symbols: ['RELIANCE', 'TCS', 'INFY'],
        ),
      ];

      await loadController();

      await container
          .read(watchlistsProvider.notifier)
          .reorderStocks(watchlistId: 'one', oldIndex: 0, newIndex: 2);

      expect(currentWatchlists().single.stockSymbols, [
        'TCS',
        'INFY',
        'RELIANCE',
      ]);
    });

    test('keeps the previous state when a mutation fails', () async {
      repository.watchlists = [_watchlist(id: 'one', name: 'Existing')];

      await loadController();

      repository.failNextCreate = true;

      await expectLater(
        container
            .read(watchlistsProvider.notifier)
            .createWatchlist('New Watchlist'),
        throwsA(isA<StateError>()),
      );

      final watchlists = currentWatchlists();

      expect(watchlists, hasLength(1));
      expect(watchlists.single.name, 'Existing');
    });

    test('refresh reloads data changed outside the controller', () async {
      repository.watchlists = [_watchlist(id: 'one', name: 'Original')];

      await loadController();

      repository.watchlists = [
        _watchlist(id: 'two', name: 'Updated externally'),
      ];

      await container.read(watchlistsProvider.notifier).refresh();

      final watchlists = currentWatchlists();

      expect(watchlists, hasLength(1));
      expect(watchlists.single.id, 'two');
      expect(watchlists.single.name, 'Updated externally');
    });

    test('rejects an unsupported stock and preserves provider state', () async {
      repository.watchlists = [_watchlist(id: 'one', name: 'My Stocks')];

      await loadController();

      await expectLater(
        container
            .read(watchlistsProvider.notifier)
            .addStock(watchlistId: 'one', symbol: 'NOT_A_STOCK'),
        throwsA(isA<Exception>()),
      );

      expect(currentWatchlists(), hasLength(1));
      expect(currentWatchlists().single.stockSymbols, isEmpty);
    });

    test(
      'rejects duplicate stock additions and preserves provider state',
      () async {
        repository.watchlists = [
          _watchlist(id: 'one', name: 'My Stocks', symbols: ['RELIANCE']),
        ];

        await loadController();

        await expectLater(
          container
              .read(watchlistsProvider.notifier)
              .addStock(watchlistId: 'one', symbol: 'RELIANCE'),
          throwsA(isA<Exception>()),
        );

        expect(currentWatchlists().single.stockSymbols, ['RELIANCE']);
      },
    );
  });
}

WatchlistEntity _watchlist({
  required String id,
  required String name,
  List<String> symbols = const [],
}) {
  final now = DateTime.utc(2026, 1, 1);

  return WatchlistEntity(
    id: id,
    name: name,
    stockSymbols: symbols,
    createdAt: now,
    updatedAt: now,
  );
}

class _FakeWatchlistRepository implements WatchlistRepository {
  List<WatchlistEntity> watchlists = [];

  bool failNextCreate = false;

  @override
  Future<List<WatchlistEntity>> getWatchlists() async {
    return List<WatchlistEntity>.of(watchlists);
  }

  @override
  Future<void> createWatchlist(WatchlistEntity watchlist) async {
    if (failNextCreate) {
      failNextCreate = false;
      throw StateError('Simulated repository failure.');
    }

    if (watchlists.any((item) => item.id == watchlist.id)) {
      throw StateError('Watchlist ID already exists.');
    }

    watchlists = [...watchlists, watchlist];
  }

  @override
  Future<void> renameWatchlist({
    required String id,
    required String newName,
  }) async {
    final index = watchlists.indexWhere((item) => item.id == id);

    if (index < 0) {
      throw StateError('Watchlist not found.');
    }

    watchlists[index] = watchlists[index].copyWith(
      name: newName,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteWatchlist(String id) async {
    watchlists = watchlists.where((item) => item.id != id).toList();
  }

  @override
  Future<void> addStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final index = watchlists.indexWhere((item) => item.id == watchlistId);

    if (index < 0) {
      throw StateError('Watchlist not found.');
    }

    final existing = watchlists[index];

    if (existing.containsStock(symbol)) {
      throw StateError('Stock already exists.');
    }

    watchlists[index] = existing.copyWith(
      stockSymbols: [...existing.stockSymbols, symbol],
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> removeStock({
    required String watchlistId,
    required String symbol,
  }) async {
    final index = watchlists.indexWhere((item) => item.id == watchlistId);

    if (index < 0) {
      throw StateError('Watchlist not found.');
    }

    final existing = watchlists[index];

    watchlists[index] = existing.copyWith(
      stockSymbols: existing.stockSymbols
          .where((item) => item != symbol)
          .toList(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> reorderStocks({
    required String watchlistId,
    required int oldIndex,
    required int newIndex,
  }) async {
    final index = watchlists.indexWhere((item) => item.id == watchlistId);

    if (index < 0) {
      throw StateError('Watchlist not found.');
    }

    final symbols = List<String>.of(watchlists[index].stockSymbols);

    final item = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, item);

    watchlists[index] = watchlists[index].copyWith(
      stockSymbols: symbols,
      updatedAt: DateTime.now(),
    );
  }
}
