import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/domain/entities/stock_entity.dart';
import 'package:trade_x/features/market/domain/repositories/market_repository.dart';
import 'package:trade_x/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trade_x/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/domain/usecases/watchlist_usecases.dart';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> watchlistsBox;
  late WatchlistRepositoryImpl repository;
  late _FakeMarketRepository marketRepository;

  Future<void> openDatabase() async {
    watchlistsBox = await Hive.openBox<dynamic>(AppConstants.watchlistsBox);

    repository = WatchlistRepositoryImpl(
      WatchlistLocalDataSource(watchlistsBox),
    );

    marketRepository = _FakeMarketRepository();
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_watchlist_test_',
    );

    Hive.init(temporaryDirectory.path);
    await openDatabase();
  });

  tearDown(() async {
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  group('WatchlistRepositoryImpl', () {
    test('creates and retrieves multiple watchlists', () async {
      final first = _watchlist(
        id: 'watchlist-1',
        name: 'Long Term',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final second = _watchlist(
        id: 'watchlist-2',
        name: 'Short Term',
        createdAt: DateTime.utc(2026, 1, 2),
      );

      await repository.createWatchlist(first);
      await repository.createWatchlist(second);

      final watchlists = await repository.getWatchlists();

      expect(watchlists, hasLength(2));
      expect(watchlists[0].id, 'watchlist-1');
      expect(watchlists[1].id, 'watchlist-2');
    });

    test('rejects creating a watchlist with an existing ID', () async {
      await repository.createWatchlist(
        _watchlist(id: 'same-id', name: 'First'),
      );

      await expectLater(
        repository.createWatchlist(_watchlist(id: 'same-id', name: 'Second')),
        throwsA(isA<StateError>()),
      );
    });

    test('renames a watchlist while retaining its stocks', () async {
      await repository.createWatchlist(
        _watchlist(
          id: 'watchlist-1',
          name: 'Old Name',
          symbols: ['RELIANCE', 'TCS'],
        ),
      );

      await repository.renameWatchlist(id: 'watchlist-1', newName: 'New Name');

      final watchlist = (await repository.getWatchlists()).single;

      expect(watchlist.name, 'New Name');
      expect(watchlist.stockSymbols, ['RELIANCE', 'TCS']);
    });

    test('adds and removes stocks without changing other watchlists', () async {
      await repository.createWatchlist(
        _watchlist(id: 'watchlist-1', name: 'First'),
      );
      await repository.createWatchlist(
        _watchlist(id: 'watchlist-2', name: 'Second'),
      );

      await repository.addStock(watchlistId: 'watchlist-1', symbol: 'RELIANCE');
      await repository.addStock(watchlistId: 'watchlist-2', symbol: 'RELIANCE');
      await repository.addStock(watchlistId: 'watchlist-1', symbol: 'TCS');

      await repository.removeStock(
        watchlistId: 'watchlist-1',
        symbol: 'RELIANCE',
      );

      final watchlists = await repository.getWatchlists();
      final first = watchlists.firstWhere((item) => item.id == 'watchlist-1');
      final second = watchlists.firstWhere((item) => item.id == 'watchlist-2');

      expect(first.stockSymbols, ['TCS']);
      expect(second.stockSymbols, ['RELIANCE']);
    });

    test('reorders stocks and persists the new order', () async {
      await repository.createWatchlist(
        _watchlist(
          id: 'watchlist-1',
          name: 'My Stocks',
          symbols: ['RELIANCE', 'TCS', 'INFY'],
        ),
      );

      await repository.reorderStocks(
        watchlistId: 'watchlist-1',
        oldIndex: 0,
        newIndex: 2,
      );

      final watchlist = (await repository.getWatchlists()).single;

      expect(watchlist.stockSymbols, ['TCS', 'INFY', 'RELIANCE']);
    });

    test('rejects invalid reorder indexes', () async {
      await repository.createWatchlist(
        _watchlist(
          id: 'watchlist-1',
          name: 'My Stocks',
          symbols: ['RELIANCE', 'TCS'],
        ),
      );

      await expectLater(
        repository.reorderStocks(
          watchlistId: 'watchlist-1',
          oldIndex: 0,
          newIndex: 5,
        ),
        throwsA(isA<RangeError>()),
      );
    });

    test('deletes a watchlist', () async {
      await repository.createWatchlist(
        _watchlist(id: 'watchlist-1', name: 'To Delete'),
      );

      await repository.deleteWatchlist('watchlist-1');

      expect(await repository.getWatchlists(), isEmpty);
    });

    test('returns watchlists in creation-time order', () async {
      await repository.createWatchlist(
        _watchlist(
          id: 'later',
          name: 'Later',
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      );

      await repository.createWatchlist(
        _watchlist(
          id: 'earlier',
          name: 'Earlier',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      final watchlists = await repository.getWatchlists();

      expect(watchlists.map((item) => item.id).toList(), ['earlier', 'later']);
    });
  });

  group('Watchlist use cases', () {
    test('rejects duplicate watchlist names regardless of case', () async {
      await CreateWatchlist(repository).call(
        id: 'watchlist-1',
        name: 'My Portfolio',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await expectLater(
        CreateWatchlist(repository).call(
          id: 'watchlist-2',
          name: '  my portfolio  ',
          createdAt: DateTime.utc(2026, 1, 2),
        ),
        throwsA(isA<DomainException>()),
      );
    });

    test('rejects blank watchlist names', () async {
      await expectLater(
        CreateWatchlist(repository).call(
          id: 'watchlist-1',
          name: '   ',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        throwsA(isA<DomainException>()),
      );
    });

    test('rejects duplicate stocks in the same watchlist', () async {
      await CreateWatchlist(repository).call(
        id: 'watchlist-1',
        name: 'My Stocks',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final addStock = AddStockToWatchlist(
        repository: repository,
        marketRepository: marketRepository,
      );

      await addStock.call(watchlistId: 'watchlist-1', symbol: 'RELIANCE');

      await expectLater(
        addStock.call(watchlistId: 'watchlist-1', symbol: 'RELIANCE'),
        throwsA(isA<DomainException>()),
      );
    });

    test('allows the same stock in different watchlists', () async {
      await CreateWatchlist(repository).call(
        id: 'watchlist-1',
        name: 'First',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await CreateWatchlist(repository).call(
        id: 'watchlist-2',
        name: 'Second',
        createdAt: DateTime.utc(2026, 1, 2),
      );

      final addStock = AddStockToWatchlist(
        repository: repository,
        marketRepository: marketRepository,
      );

      await addStock.call(watchlistId: 'watchlist-1', symbol: 'RELIANCE');

      await addStock.call(watchlistId: 'watchlist-2', symbol: 'RELIANCE');

      final watchlists = await repository.getWatchlists();

      expect(
        watchlists.every(
          (watchlist) => watchlist.stockSymbols.contains('RELIANCE'),
        ),
        isTrue,
      );
    });

    test(
      'rejects renaming to another watchlist name regardless of case',
      () async {
        await CreateWatchlist(repository).call(
          id: 'watchlist-1',
          name: 'Long Term',
          createdAt: DateTime.utc(2026, 1, 1),
        );

        await CreateWatchlist(repository).call(
          id: 'watchlist-2',
          name: 'Short Term',
          createdAt: DateTime.utc(2026, 1, 2),
        );

        await expectLater(
          RenameWatchlist(repository)
              .call(id: 'watchlist-2', newName: '  LONG TERM  '),
          throwsA(isA<DomainException>()),
        );

        final watchlists = await repository.getWatchlists();

        expect(
          watchlists.firstWhere((item) => item.id == 'watchlist-2').name,
          'Short Term',
        );
      },
    );

    test('rejects symbols outside the supported stock list', () async {
      await CreateWatchlist(repository).call(
        id: 'watchlist-1',
        name: 'My Stocks',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final addStock = AddStockToWatchlist(
        repository: repository,
        marketRepository: marketRepository,
      );

      await expectLater(
        addStock.call(watchlistId: 'watchlist-1', symbol: 'NOT_A_STOCK'),
        throwsA(isA<DomainException>()),
      );
    });
  });

  test('watchlists and stock order survive a database restart', () async {
    await repository.createWatchlist(
      _watchlist(
        id: 'watchlist-1',
        name: 'Long Term',
        symbols: ['RELIANCE', 'TCS', 'INFY'],
      ),
    );

    await repository.createWatchlist(
      _watchlist(id: 'watchlist-2', name: 'Short Term', symbols: ['SBIN']),
    );

    await repository.reorderStocks(
      watchlistId: 'watchlist-1',
      oldIndex: 0,
      newIndex: 2,
    );

    await repository.renameWatchlist(
      id: 'watchlist-2',
      newName: 'Swing Trades',
    );

    await Hive.close();

    Hive.init(temporaryDirectory.path);
    await openDatabase();

    final restored = await repository.getWatchlists();

    expect(restored, hasLength(2));

    final longTerm = restored.firstWhere((item) => item.id == 'watchlist-1');
    final swingTrades = restored.firstWhere((item) => item.id == 'watchlist-2');

    expect(longTerm.name, 'Long Term');
    expect(longTerm.stockSymbols, ['TCS', 'INFY', 'RELIANCE']);

    expect(swingTrades.name, 'Swing Trades');
    expect(swingTrades.stockSymbols, ['SBIN']);
  });
}

WatchlistEntity _watchlist({
  required String id,
  required String name,
  List<String> symbols = const [],
  DateTime? createdAt,
}) {
  final timestamp = createdAt ?? DateTime.utc(2026, 1, 1);

  return WatchlistEntity(
    id: id,
    name: name,
    stockSymbols: symbols,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

class _FakeMarketRepository implements MarketRepository {
  @override
  List<StockEntity> getAvailableStocks() {
    return StockConstants.stocks.map((stock) {
      return StockEntity(
        symbol: stock.symbol,
        companyName: stock.companyName,
        startingPricePaise: stock.startingPricePaise,
      );
    }).toList();
  }

  @override
  MarketPriceEntity? getLatestPrice(String symbol) => null;

  @override
  Stream<MarketPriceEntity> watchPrice(String symbol) {
    return const Stream<MarketPriceEntity>.empty();
  }

  @override
  Stream<MarketPriceEntity> watchAllPrices() {
    return const Stream<MarketPriceEntity>.empty();
  }
}
