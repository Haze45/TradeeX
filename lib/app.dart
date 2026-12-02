import 'package:flutter/material.dart';

import 'package:trade_x/app/router.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: AppRouter.router,
    );
  }
}
