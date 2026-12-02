import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/app.dart';
import 'package:trade_x/core/database/hive_initializer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveInitializer.initialize();

  runApp(const ProviderScope(child: TradingApp()));
}
