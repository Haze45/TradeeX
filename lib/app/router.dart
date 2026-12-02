import 'package:go_router/go_router.dart';

import 'package:trade_x/features/dashboard/presentation/views/dashboard_view.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) {
          return const DashboardView();
        },
      ),
    ],
  );
}
