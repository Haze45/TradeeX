import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';

/// Emits the current wallet and holdings snapshot, then subsequent changes.
final portfolioProvider = StreamProvider<PortfolioEntity>((ref) {
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.watchPortfolio();
});

/// Loads persisted order history.
final orderHistoryProvider = FutureProvider<List<OrderEntity>>((ref) {
  final repository = ref.watch(portfolioRepositoryProvider);
  return repository.getOrderHistory();
});
