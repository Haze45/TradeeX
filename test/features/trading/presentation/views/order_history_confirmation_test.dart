import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';
import 'package:trade_x/features/trading/presentation/views/order_confirmation_view.dart';
import 'package:trade_x/features/trading/presentation/views/order_history_view.dart';

void main() {
  final buyOrder = OrderEntity(
    id: 'order-buy-001',
    symbol: 'RELIANCE',
    side: OrderSide.buy,
    quantity: 2,
    executionPricePaise: 100000,
    totalValuePaise: 200000,
    executedAt: DateTime.utc(2026, 1, 1, 10, 30),
  );

  final sellOrder = OrderEntity(
    id: 'order-sell-001',
    symbol: 'TCS',
    side: OrderSide.sell,
    quantity: 1,
    executionPricePaise: 350000,
    totalValuePaise: 350000,
    executedAt: DateTime.utc(2026, 1, 2, 11, 45),
  );

  Widget buildConfirmationApp(OrderEntity order) {
    final router = GoRouter(
      initialLocation: '/confirmation',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Dashboard destination')),
          ),
        ),
        GoRoute(
          path: '/confirmation',
          builder: (context, state) {
            return OrderConfirmationView(order: order);
          },
        ),
      ],
    );

    return MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router);
  }

  Widget buildHistoryApp({required List<OrderEntity> orders}) {
    final router = GoRouter(
      initialLocation: '/orders',
      routes: [
        GoRoute(
          path: '/orders',
          builder: (context, state) => const OrderHistoryView(),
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

    return ProviderScope(
      overrides: [orderHistoryProvider.overrideWith((ref) async => orders)],
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
      ),
    );
  }

  group('OrderConfirmationView', () {
    testWidgets('shows successful BUY order details', (tester) async {
      await tester.pumpWidget(buildConfirmationApp(buyOrder));
      await tester.pumpAndSettle();

      expect(find.text('Order executed successfully'), findsOneWidget);
      expect(find.text('Bought 2 shares of RELIANCE'), findsOneWidget);
      expect(find.text('Executed'), findsOneWidget);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('order-buy-001'), findsOneWidget);

      expect(find.text(MoneyFormatter.formatPaise(100000)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatPaise(200000)), findsOneWidget);
    });

    testWidgets('shows successful SELL order details', (tester) async {
      await tester.pumpWidget(buildConfirmationApp(sellOrder));
      await tester.pumpAndSettle();

      expect(find.text('Sold 1 shares of TCS'), findsOneWidget);
      expect(find.text('SELL'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.text('order-sell-001'), findsOneWidget);

      expect(find.text(MoneyFormatter.formatPaise(350000)), findsNWidgets(2));
    });

    testWidgets('shows execution date and time label', (tester) async {
      await tester.pumpWidget(buildConfirmationApp(buyOrder));
      await tester.pumpAndSettle();

      expect(find.text('Executed at'), findsOneWidget);
    });

    testWidgets('back to dashboard navigates to dashboard', (tester) async {
      await tester.pumpWidget(buildConfirmationApp(buyOrder));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back to dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard destination'), findsOneWidget);
    });
  });

  group('OrderHistoryView', () {
    testWidgets('shows empty state when there are no orders', (tester) async {
      await tester.pumpWidget(buildHistoryApp(orders: []));
      await tester.pumpAndSettle();

      expect(find.text('Order history'), findsOneWidget);
      expect(find.text('No orders yet'), findsOneWidget);
      expect(
        find.text('Your completed Buy and Sell orders will appear here.'),
        findsOneWidget,
      );
    });

    testWidgets('shows BUY and SELL order cards', (tester) async {
      await tester.pumpWidget(buildHistoryApp(orders: [buyOrder, sellOrder]));
      await tester.pumpAndSettle();

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.text('SELL'), findsOneWidget);

      expect(find.text('2 shares'), findsOneWidget);
      expect(find.text('1 shares'), findsOneWidget);

      expect(find.text(MoneyFormatter.formatPaise(200000)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatPaise(350000)), findsOneWidget);
    });

    testWidgets('shows execution price for each order', (tester) async {
      await tester.pumpWidget(buildHistoryApp(orders: [buyOrder, sellOrder]));
      await tester.pumpAndSettle();

      expect(find.text(MoneyFormatter.formatPaise(100000)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatPaise(350000)), findsOneWidget);
    });

    testWidgets('tapping an order opens its stock trade ticket route', (
      tester,
    ) async {
      await tester.pumpWidget(buildHistoryApp(orders: [buyOrder]));
      await tester.pumpAndSettle();

      await tester.tap(find.text('RELIANCE'));
      await tester.pumpAndSettle();

      expect(find.text('Trade RELIANCE'), findsOneWidget);
    });

    testWidgets('refresh action is present', (tester) async {
      await tester.pumpWidget(buildHistoryApp(orders: [buyOrder]));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Refresh order history'), findsOneWidget);
    });

    testWidgets('shows multiple order cards', (tester) async {
      await tester.pumpWidget(
        buildHistoryApp(orders: [buyOrder, sellOrder, buyOrder]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsNWidgets(3));
    });
  });
}
