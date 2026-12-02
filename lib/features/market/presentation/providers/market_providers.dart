import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trade_x/features/market/data/datasources/mock_market_feed.dart';
import 'package:trade_x/features/market/data/repositories/market_repository_impl.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';

final marketRepositoryProvider = Provider<MarketRepositoryImpl>((ref) {
  final feed = MockMarketFeed();
  final repository = MarketRepositoryImpl(feed);

  repository.start();

  ref.onDispose(() {
    unawaited(repository.dispose());
  });

  return repository;
});

final marketPriceProvider = StreamProvider.autoDispose
    .family<MarketPriceEntity, String>((ref, symbol) {
      final repository = ref.watch(marketRepositoryProvider);
      return repository.watchPrice(symbol);
    });

/// Stream of all stock updates for overview surfaces that need the whole feed.
final allMarketPricesProvider = StreamProvider<MarketPriceEntity>((ref) {
  final repository = ref.watch(marketRepositoryProvider);
  return repository.watchAllPrices();
});
