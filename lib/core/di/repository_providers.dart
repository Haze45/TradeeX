import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive_ce.dart';

import 'package:trade_x/core/constants/app_constants.dart';

import 'package:trade_x/features/holdings/data/repositories/holdings_repository_impl.dart';
import 'package:trade_x/features/holdings/domain/repositories/holdings_repository.dart';

import 'package:trade_x/features/market/presentation/providers/market_providers.dart';

import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

import 'package:trade_x/features/watchlist/data/datasources/watchlist_local_data_source.dart';
import 'package:trade_x/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trade_x/features/watchlist/domain/repositories/watchlist_repository.dart';

final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  final box = Hive.box<dynamic>(AppConstants.watchlistsBox);

  final dataSource = WatchlistLocalDataSource(box);

  return WatchlistRepositoryImpl(dataSource);
});

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  final portfolioBox = Hive.box<dynamic>(AppConstants.portfolioBox);
  final ordersBox = Hive.box<dynamic>(AppConstants.ordersBox);
  final settingsBox = Hive.box<dynamic>(AppConstants.settingsBox);

  final repository = PortfolioRepositoryImpl(
    portfolioDataSource: PortfolioLocalDataSource(portfolioBox),
    orderDataSource: OrderLocalDataSource(ordersBox),
    settingsBox: settingsBox,
  );

  ref.onDispose(() {
    unawaited(repository.dispose());
  });

  return repository;
});

final holdingsRepositoryProvider = Provider<HoldingsRepository>((ref) {
  return HoldingsRepositoryImpl(
    portfolioRepository: ref.watch(portfolioRepositoryProvider),
    marketRepository: ref.watch(marketRepositoryProvider),
  );
});
