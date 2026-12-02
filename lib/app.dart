import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/app/router.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';

class TradingApp extends ConsumerStatefulWidget {
  const TradingApp({super.key});

  @override
  ConsumerState<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends ConsumerState<TradingApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final marketRepository = ref.read(marketRepositoryProvider);

    switch (state) {
      case AppLifecycleState.resumed:
        marketRepository.start();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        marketRepository.stop();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the shared market repository alive for the app session.
    ref.watch(marketRepositoryProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: AppRouter.router,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
