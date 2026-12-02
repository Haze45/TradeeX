import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_selector.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_states.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_stock_list.dart';

void main() {
  late MockMarketFeed feed;
  late MarketRepositoryImpl marketRepository;

  setUp(() {
    feed = MockMarketFeed();
    marketRepository = MarketRepositoryImpl(feed);
  });

  tearDown(() async {
    await marketRepository.dispose();
  });

  Widget buildTestApp(Widget child, {bool provideMarket = false}) {
    return ProviderScope(
      overrides: provideMarket
          ? [marketRepositoryProvider.overrideWithValue(marketRepository)]
          : [],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  group('EmptyWatchlistsState', () {
    testWidgets('shows empty message and create button', (tester) async {
      var createTapped = false;

      await tester.pumpWidget(
        buildTestApp(EmptyWatchlistsState(onCreate: () => createTapped = true)),
      );

      expect(find.text('No watchlists yet'), findsOneWidget);
      expect(
        find.text('Create a watchlist to keep your favourite stocks together.'),
        findsOneWidget,
      );
      expect(find.text('Create watchlist'), findsOneWidget);

      await tester.tap(find.text('Create watchlist'));
      await tester.pump();

      expect(createTapped, isTrue);
    });
  });

  group('EmptyStocksState', () {
    testWidgets('shows empty stock message and add action', (tester) async {
      var addTapped = false;

      await tester.pumpWidget(
        buildTestApp(EmptyStocksState(onAdd: () => addTapped = true)),
      );

      expect(find.text('Your watchlist is empty'), findsOneWidget);
      expect(find.text('Add your first stock'), findsOneWidget);

      await tester.tap(find.text('Add your first stock'));
      await tester.pump();

      expect(addTapped, isTrue);
    });
  });

  group('WatchlistErrorState', () {
    testWidgets('retry button invokes callback', (tester) async {
      var retryTapped = false;

      await tester.pumpWidget(
        buildTestApp(WatchlistErrorState(onRetry: () => retryTapped = true)),
      );

      expect(find.text('Could not load your watchlists.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(retryTapped, isTrue);
    });
  });

  group('WatchlistSelector', () {
    testWidgets('shows selected watchlist and available options', (
      tester,
    ) async {
      final watchlists = [
        _watchlist(id: 'one', name: 'Long Term'),
        _watchlist(id: 'two', name: 'Short Term'),
      ];

      await tester.pumpWidget(
        buildTestApp(
          WatchlistSelector(
            watchlists: watchlists,
            selected: watchlists.first,
            onSelected: (_) {},
            onCreate: () {},
            onRename: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('Long Term'), findsOneWidget);

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      expect(find.text('Short Term'), findsOneWidget);
    });

    testWidgets('selecting another watchlist invokes callback', (tester) async {
      final watchlists = [
        _watchlist(id: 'one', name: 'Long Term'),
        _watchlist(id: 'two', name: 'Short Term'),
      ];

      WatchlistEntity? selected;

      await tester.pumpWidget(
        buildTestApp(
          WatchlistSelector(
            watchlists: watchlists,
            selected: watchlists.first,
            onSelected: (value) => selected = value,
            onCreate: () {},
            onRename: () {},
            onDelete: () {},
          ),
        ),
      );

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Short Term').last);
      await tester.pumpAndSettle();

      expect(selected?.id, 'two');
    });

    testWidgets('create button invokes callback', (tester) async {
      var createTapped = false;

      final watchlist = _watchlist(id: 'one', name: 'Long Term');

      await tester.pumpWidget(
        buildTestApp(
          WatchlistSelector(
            watchlists: [watchlist],
            selected: watchlist,
            onSelected: (_) {},
            onCreate: () => createTapped = true,
            onRename: () {},
            onDelete: () {},
          ),
        ),
      );

      await tester.tap(find.byTooltip('Create watchlist'));
      await tester.pump();

      expect(createTapped, isTrue);
    });

    testWidgets('rename and delete menu options invoke callbacks', (
      tester,
    ) async {
      var renameTapped = false;
      var deleteTapped = false;

      final watchlist = _watchlist(id: 'one', name: 'Long Term');

      await tester.pumpWidget(
        buildTestApp(
          WatchlistSelector(
            watchlists: [watchlist],
            selected: watchlist,
            onSelected: (_) {},
            onCreate: () {},
            onRename: () => renameTapped = true,
            onDelete: () => deleteTapped = true,
          ),
        ),
      );

      await tester.tap(find.byTooltip('Watchlist options'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();

      expect(renameTapped, isTrue);

      await tester.tap(find.byTooltip('Watchlist options'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(deleteTapped, isTrue);
    });
  });

  group('WatchlistStockList', () {
    testWidgets('renders stocks and live price snapshots', (tester) async {
      final watchlist = _watchlist(
        id: 'one',
        name: 'My Stocks',
        symbols: ['RELIANCE', 'TCS'],
      );

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: watchlist,
              isMutating: false,
              onAdd: () {},
              onRemove: (_) {},
              onReorder: (_, _) {},
              onStockTap: (_) {},
            ),
          ),
          provideMarket: true,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('2 stocks'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);

      // Both rows receive their initial price from the shared feed.
      expect(find.text('Unavailable'), findsNothing);
      expect(find.text('—'), findsNothing);
    });

    testWidgets('add stock button invokes callback', (tester) async {
      var addTapped = false;

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: _watchlist(
                id: 'one',
                name: 'My Stocks',
                symbols: ['RELIANCE'],
              ),
              isMutating: false,
              onAdd: () => addTapped = true,
              onRemove: (_) {},
              onReorder: (_, _) {},
              onStockTap: (_) {},
            ),
          ),
          provideMarket: true,
        ),
      );

      await tester.tap(find.text('Add stock'));
      await tester.pump();

      expect(addTapped, isTrue);
    });

    testWidgets('tapping a stock invokes stock callback', (tester) async {
      String? tappedSymbol;

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: _watchlist(
                id: 'one',
                name: 'My Stocks',
                symbols: ['RELIANCE'],
              ),
              isMutating: false,
              onAdd: () {},
              onRemove: (_) {},
              onReorder: (_, _) {},
              onStockTap: (symbol) => tappedSymbol = symbol,
            ),
          ),
          provideMarket: true,
        ),
      );

      await tester.tap(find.text('RELIANCE'));
      await tester.pump();

      expect(tappedSymbol, 'RELIANCE');
    });

    testWidgets('remove menu invokes callback with stock symbol', (
      tester,
    ) async {
      String? removedSymbol;

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: _watchlist(
                id: 'one',
                name: 'My Stocks',
                symbols: ['RELIANCE'],
              ),
              isMutating: false,
              onAdd: () {},
              onRemove: (symbol) => removedSymbol = symbol,
              onReorder: (_, _) {},
              onStockTap: (_) {},
            ),
          ),
          provideMarket: true,
        ),
      );

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remove from watchlist'));
      await tester.pumpAndSettle();

      expect(removedSymbol, 'RELIANCE');
    });

    testWidgets('disables add and remove controls during mutation', (
      tester,
    ) async {
      var addTapped = false;
      String? removedSymbol;

      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: _watchlist(
                id: 'one',
                name: 'My Stocks',
                symbols: ['RELIANCE'],
              ),
              isMutating: true,
              onAdd: () => addTapped = true,
              onRemove: (symbol) => removedSymbol = symbol,
              onReorder: (_, _) {},
              onStockTap: (_) {},
            ),
          ),
          provideMarket: true,
        ),
      );

      final addButton = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Add stock'),
      );

      expect(addButton.onPressed, isNull);

      final menu = tester.widget<PopupMenuButton<String>>(
        find.byType(PopupMenuButton<String>),
      );

      expect(menu.enabled, isFalse);
      expect(addTapped, isFalse);
      expect(removedSymbol, isNull);
    });

    testWidgets('renders an empty list with zero stocks', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          SizedBox(
            height: 600,
            child: WatchlistStockList(
              watchlist: _watchlist(id: 'one', name: 'Empty'),
              isMutating: false,
              onAdd: () {},
              onRemove: (_) {},
              onReorder: (_, _) {},
              onStockTap: (_) {},
            ),
          ),
          provideMarket: true,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('0 stocks'), findsOneWidget);
      expect(find.text('RELIANCE'), findsNothing);
    });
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
