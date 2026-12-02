import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/di/repository_providers.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/entities/portfolio_summary_entity.dart';
import 'package:trade_x/features/holdings/domain/usecases/calculate_portfolio_summary.dart';
import 'package:trade_x/features/holdings/domain/usecases/sort_holdings.dart';

/// Live positions derived from persisted holdings and the shared price feed.
final holdingsProvider = StreamProvider<List<HoldingPositionEntity>>((ref) {
  final repository = ref.watch(holdingsRepositoryProvider);
  return repository.watchHoldings();
});

/// P&L and current value default to descending.
/// Symbols default to alphabetical ascending.
final sortedHoldingsProvider =
    Provider.family<AsyncValue<List<HoldingPositionEntity>>, HoldingsSortType>((
      ref,
      sortType,
    ) {
      final holdings = ref.watch(holdingsProvider);

      final descending = sortType != HoldingsSortType.symbol;

      return holdings.whenData(
        (items) => const SortHoldings().call(
          holdings: items,
          sortType: sortType,
          descending: descending,
        ),
      );
    });

/// Summary is calculated from the same live rows shown in Holdings.
final portfolioSummaryProvider = Provider<AsyncValue<PortfolioSummaryEntity>>((
  ref,
) {
  final holdings = ref.watch(holdingsProvider);

  return holdings.whenData(
    (items) => const CalculatePortfolioSummary().call(items),
  );
});
