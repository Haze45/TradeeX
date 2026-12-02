import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:trade_x/core/constants/app_constants.dart';

class HiveInitializer {
  HiveInitializer._();

  static Future<void> initialize() async {
    await Hive.initFlutter();

    await Future.wait([
      Hive.openBox<dynamic>(AppConstants.watchlistsBox),
      Hive.openBox<dynamic>(AppConstants.portfolioBox),
      Hive.openBox<dynamic>(AppConstants.ordersBox),
      Hive.openBox<dynamic>(AppConstants.settingsBox),
    ]);
  }
}
