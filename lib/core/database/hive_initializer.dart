import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:trade_x/core/constants/app_constants.dart';

class HiveInitializer {
  HiveInitializer._();

  static bool _hiveInitialized = false;
  static Future<void>? _initialization;

  static Future<void> initialize() {
    final existingInitialization = _initialization;

    if (existingInitialization != null) {
      return existingInitialization;
    }

    final initialization = _initializeWithRetry();

    _initialization = initialization;

    return initialization;
  }

  static Future<void> _initializeWithRetry() async {
    try {
      if (!_hiveInitialized) {
        await Hive.initFlutter();
        _hiveInitialized = true;
      }

      await _openBoxIfNeeded(AppConstants.watchlistsBox);
      await _openBoxIfNeeded(AppConstants.portfolioBox);
      await _openBoxIfNeeded(AppConstants.ordersBox);
      await _openBoxIfNeeded(AppConstants.settingsBox);
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  static Future<void> _openBoxIfNeeded(String name) async {
    if (Hive.isBoxOpen(name)) {
      return;
    }

    await Hive.openBox<dynamic>(name);
  }
}
