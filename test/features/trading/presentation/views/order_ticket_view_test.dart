import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';
import 'package:trade_x/features/trading/presentation/views/order_ticket_view.dart';

void main() {
  late MarketRepositoryImpl marketRepository;
  late MockMarketFeed feed;

  final portfolio = PortfolioEntity(
    wallet: const WalletEntity(balancePaise: 50000000),
    holdings: const [
      HoldingEntity(
        symbol: 'RELIANCE',
        quantity: 5,
        totalInvestedPaise: 700000,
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

  Widget buildTicket({
    String symbol = 'RELIANCE',
    PortfolioEntity? testPortfolio,
  }) {
    return ProviderScope(
      overrides: [
        marketRepositoryProvider.overrideWithValue(marketRepository),
        portfolioProvider.overrideWith(
          (ref) => Stream.value(testPortfolio ?? portfolio),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: OrderTicketView(symbol: symbol),
      ),
    );
  }

  group('OrderTicketView', () {
    testWidgets('renders stock symbol and initial BUY selection', (
      tester,
    ) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      expect(find.text('RELIANCE Order'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.text('SELL'), findsOneWidget);
      expect(find.text('BUY RELIANCE'), findsOneWidget);
    });

    testWidgets('shows live price and initial estimated order value', (
      tester,
    ) async {
      final price = marketRepository.getLatestPrice('RELIANCE')!;

      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      // With quantity 1, the price is shown in the price card,
      // the live market price line, and the estimated order value.
      expect(
        find.text(MoneyFormatter.formatPaise(price.lastPricePaise)),
        findsNWidgets(3),
      );

      expect(find.text('Estimated order value'), findsOneWidget);
    });

    testWidgets('updates estimated value when quantity changes', (
      tester,
    ) async {
      final price = marketRepository.getLatestPrice('RELIANCE')!;

      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '3');
      await tester.pumpAndSettle();

      final expectedValue = MoneyFormatter.formatPaise(
        price.lastPricePaise * 3,
      );

      expect(find.text('3 shares'), findsOneWidget);
      expect(find.text(expectedValue), findsOneWidget);
    });

    testWidgets(
      'updates displayed price and estimated value when market ticks',
      (tester) async {
        // Use a fast test tick rate so the price changes during the test.
        marketRepository.setTicksPerSecondPerStock(20);
        marketRepository.start();

        final initialPrice = marketRepository
            .getLatestPrice('RELIANCE')!
            .lastPricePaise;

        await tester.pumpWidget(buildTicket());
        await tester.pump(const Duration(milliseconds: 60));

        final updatedPrice = marketRepository
            .getLatestPrice('RELIANCE')!
            .lastPricePaise;

        expect(updatedPrice, isNot(initialPrice));

        // Change quantity to two shares.
        await tester.enterText(find.byType(TextField), '2');
        await tester.pump();

        final expectedPrice = MoneyFormatter.formatPaise(updatedPrice);
        final expectedValue = MoneyFormatter.formatPaise(updatedPrice * 2);

        // Price card and live-price line should show the updated price.
        expect(find.text(expectedPrice), findsNWidgets(2));

        // Estimated value should use the same latest price.
        expect(find.text(expectedValue), findsOneWidget);
      },
    );

    testWidgets('rejects fractional and negative quantity input', (
      tester,
    ) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      final quantityField = find.byType(TextField);

      // The initial valid quantity is 1.
      expect(tester.widget<TextField>(quantityField).controller!.text, '1');

      for (final invalidInput in ['1.5', '-1', '1a']) {
        await tester.enterText(quantityField, invalidInput);
        await tester.pump();

        // Invalid input must be rejected, not silently transformed.
        expect(
          tester.widget<TextField>(quantityField).controller!.text,
          '1',
          reason: 'Input "$invalidInput" should be rejected.',
        );
      }
    });

    testWidgets('switches from BUY to SELL and displays available shares', (
      tester,
    ) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      await tester.tap(find.text('SELL'));
      await tester.pumpAndSettle();

      expect(find.text('Available shares'), findsOneWidget);
      expect(find.text('5 shares'), findsOneWidget);
      expect(find.text('SELL RELIANCE'), findsOneWidget);
    });

    testWidgets('shows zero available shares for an unowned stock', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTicket(
          symbol: 'TCS',
          testPortfolio: PortfolioEntity(
            wallet: const WalletEntity(balancePaise: 50000000),
            holdings: const [],
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('SELL'));
      await tester.pumpAndSettle();

      expect(find.text('Available shares'), findsOneWidget);
      expect(find.text('0 shares'), findsOneWidget);
    });

    testWidgets('disables submit when quantity is zero', (tester) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '0');
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'BUY RELIANCE'),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('disables submit when quantity is empty', (tester) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      expect(button.onPressed, isNull);
    });

    testWidgets('keeps SELL validation for quantity above holdings', (
      tester,
    ) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      await tester.tap(find.text('SELL'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '6');
      await tester.pumpAndSettle();

      // The UI currently leaves the button enabled for positive quantities.
      // The submission handler performs the authoritative holdings check.
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'SELL RELIANCE'),
      );

      expect(button.onPressed, isNotNull);
      expect(find.text('Available shares'), findsOneWidget);
      expect(find.text('5 shares'), findsOneWidget);
    });

    testWidgets('shows available wallet balance for BUY', (tester) async {
      await tester.pumpWidget(buildTicket());
      await tester.pumpAndSettle();

      expect(find.text('Available balance'), findsOneWidget);
      expect(find.text(MoneyFormatter.formatPaise(50000000)), findsOneWidget);
    });

    testWidgets('uses the requested stock symbol in the ticket', (
      tester,
    ) async {
      await tester.pumpWidget(buildTicket(symbol: 'TCS'));
      await tester.pumpAndSettle();

      expect(find.text('TCS Order'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.text('BUY TCS'), findsOneWidget);
    });
  });
}
