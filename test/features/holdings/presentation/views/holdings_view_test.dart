import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/presentation/providers/holdings_providers.dart';
import 'package:trade_x/features/holdings/presentation/views/holdings_view.dart';
import 'package:trade_x/features/holdings/presentation/widgets/holding_row.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';

void main() {
  late MockMarketFeed feed;
  late MarketRepositoryImpl marketRepository;

  final positions = <HoldingPositionEntity>[
    const HoldingPositionEntity(
      symbol: 'RELIANCE',
      quantity: 2,
      totalInvestedPaise: 200000,
      lastPricePaise: 120000,
    ),
    const HoldingPositionEntity(
      symbol: 'TCS',
      quantity: 1,
      totalInvestedPaise: 300000,
      lastPricePaise: 250000,
    ),
  ];

  final portfolio = PortfolioEntity(
    wallet: const WalletEntity(balancePaise: 50000000),
    holdings: const [
      HoldingEntity(
        symbol: 'RELIANCE',
        quantity: 2,
        totalInvestedPaise: 200000,
      ),
      HoldingEntity(
        symbol: 'TCS',
        quantity: 1,
        totalInvestedPaise: 300000,
      ),
    ],
  );

  setUp(() {
    feed = MockMarketFeed();
    marketRepository = MarketRepositoryImpl(feed);
  });

  tearDown(() async {
    await marketRepository.dispose();
  });

  GoRouter buildRouter() {
    return GoRouter(
      initialLocation: '/holdings',
      routes: [
        GoRoute(
          path: '/holdings',
          builder: (context, state) => const HoldingsView(),
        ),
        GoRoute(
          path: '/trade/:symbol',
          builder: (context, state) => Scaffold(
            body: Center(
              child: Text('Trade ${state.pathParameters['symbol']}'),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildApp({
    required List<HoldingPositionEntity> testPositions,
    PortfolioEntity? testPortfolio,
  }) {
    final router = buildRouter();

    return ProviderScope(
      overrides: [
        holdingsProvider.overrideWith(
              (ref) => Stream.value(testPositions),
        ),
        portfolioProvider.overrideWith(
              (ref) => Stream.value(testPortfolio ?? portfolio),
        ),
        marketRepositoryProvider.overrideWithValue(marketRepository),
      ],
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
      ),
    );
  }

  group('HoldingsView', () {
    testWidgets('shows the holdings app bar and portfolio overview',
            (tester) async {
          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );
          await tester.pumpAndSettle();

          expect(find.text('My Holdings'), findsOneWidget);
          expect(find.text('Portfolio overview'), findsOneWidget);
          expect(find.text('Total invested'), findsOneWidget);
          expect(find.text('Current value'), findsOneWidget);
          expect(find.text('Available cash'), findsOneWidget);
          expect(find.text('Unrealized P&L'), findsOneWidget);
        });

    testWidgets('shows correct aggregate portfolio totals',
            (tester) async {
          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );
          await tester.pumpAndSettle();

          // Invested: ₹5,000
          expect(
            find.text(MoneyFormatter.formatPaise(500000)),
            findsOneWidget,
          );

          // Current value: ₹4,900
          expect(
            find.text(MoneyFormatter.formatPaise(490000)),
            findsOneWidget,
          );

          // Unrealized loss: -₹100
          expect(
            find.text('-${MoneyFormatter.formatPaise(10000)}'),
            findsOneWidget,
          );

          // Available cash: ₹5,00,000
          expect(
            find.text(MoneyFormatter.formatPaise(50000000)),
            findsOneWidget,
          );
        });

    testWidgets('shows all holding symbols and their rows', (tester) async {
      await tester.pumpWidget(
        buildApp(testPositions: positions),
      );
      await tester.pumpAndSettle();

      expect(find.text('Positions (2)'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.byType(HoldingRow), findsNWidgets(2));
    });

    testWidgets('sort dropdown offers all supported sort types',
            (tester) async {
          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byType(DropdownButton));
          await tester.pumpAndSettle();

          expect(find.text('P&L'), findsOneWidget);
          expect(find.text('Symbol'), findsOneWidget);
          expect(find.text('Value'), findsOneWidget);
        });

    testWidgets('changing sort type to symbol reorders rows alphabetically',
            (tester) async {
          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byType(DropdownButton));
          await tester.pumpAndSettle();

          await tester.tap(find
              .text('Symbol')
              .last);
          await tester.pumpAndSettle();

          final reliancePosition = tester.getTopLeft(
            find.byKey(const ValueKey('RELIANCE')),
          );
          final tcsPosition = tester.getTopLeft(
            find.byKey(const ValueKey('TCS')),
          );

          expect(reliancePosition.dy, lessThan(tcsPosition.dy));
        });

    testWidgets('shows empty state when there are no holdings',
            (tester) async {
          await tester.pumpWidget(
            buildApp(
              testPositions: [],
              testPortfolio: PortfolioEntity(
                wallet: const WalletEntity(balancePaise: 50000000),
                holdings: const [],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('No holdings yet'), findsOneWidget);
          expect(
            find.textContaining('Your purchased stocks will appear here.'),
            findsOneWidget,
          );
          expect(
            find.text(
              'Available cash: ${MoneyFormatter.formatPaise(50000000)}',
            ),
            findsOneWidget,
          );
          expect(find.byType(HoldingRow), findsNothing);
        });

    testWidgets('refresh button is available', (tester) async {
      await tester.pumpWidget(
        buildApp(testPositions: positions),
      );
      await tester.pumpAndSettle();

      expect(
        find.byTooltip('Refresh holdings'),
        findsOneWidget,
      );
    });

    testWidgets('tapping a holding opens its trade ticket route',
            (tester) async {
          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );
          await tester.pumpAndSettle();

          await tester.tap(find
              .text('RELIANCE')
              .last);
          await tester.pumpAndSettle();

          expect(find.text('Trade RELIANCE'), findsOneWidget);
        });

    testWidgets(
      'renders without layout overflow on compact phone widths',
          (tester) async {
        for (final width in [320.0, 360.0, 390.0, 430.0]) {
          await tester.binding.setSurfaceSize(
            Size(width, 800),
          );

          await tester.pumpWidget(
            buildApp(testPositions: positions),
          );

          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Holdings screen overflowed at $width px',
          );
        }

        await tester.binding.setSurfaceSize(null);
      },
    );

    testWidgets(
      'renders with increased text scaling',
          (tester) async {
        await tester.binding.setSurfaceSize(
          const Size(320, 800),
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: buildApp(testPositions: positions),
          ),
        );

        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        await tester.binding.setSurfaceSize(null);
      },
    );

  });
}
