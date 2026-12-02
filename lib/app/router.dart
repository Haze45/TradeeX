import 'package:go_router/go_router.dart';

import 'package:trade_x/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:trade_x/features/holdings/presentation/views/holdings_view.dart';
import 'package:trade_x/features/market/presentation/views/market_view.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/presentation/views/order_confirmation_view.dart';
import 'package:trade_x/features/trading/presentation/views/order_history_view.dart';
import 'package:trade_x/features/trading/presentation/views/order_ticket_view.dart';
import 'package:trade_x/features/watchlist/presentation/views/watchlist_view.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) => const DashboardView(),
      ),
      GoRoute(
        path: '/market',
        name: 'market',
        builder: (context, state) => const MarketView(),
      ),
      GoRoute(
        path: '/watchlists',
        name: 'watchlists',
        builder: (context, state) => const WatchlistView(),
      ),
      GoRoute(
        path: '/holdings',
        name: 'holdings',
        builder: (context, state) => const HoldingsView(),
      ),
      GoRoute(
        path: '/orders',
        name: 'order-history',
        builder: (context, state) => const OrderHistoryView(),
      ),
      GoRoute(
        path: '/trade/:symbol',
        name: 'order-ticket',
        builder: (context, state) {
          final symbol = state.pathParameters['symbol']!;
          return OrderTicketView(symbol: symbol);
        },
      ),
      GoRoute(
        path: '/order-confirmation',
        name: 'order-confirmation',
        builder: (context, state) {
          final order = state.extra;

          if (order is! OrderEntity) {
            return const DashboardView();
          }

          return OrderConfirmationView(order: order);
        },
      ),
    ],
  );
}
