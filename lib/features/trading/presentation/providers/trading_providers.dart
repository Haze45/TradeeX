import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/domain/usecases/place_order.dart';

/// Provides the order use case with the shared portfolio and market
/// repositories. The execution price is read from the shared feed at submit.
final placeOrderProvider = Provider<PlaceOrder>((ref) {
  return PlaceOrder(
    portfolioRepository: ref.watch(portfolioRepositoryProvider),
    marketRepository: ref.watch(marketRepositoryProvider),
  );
});
