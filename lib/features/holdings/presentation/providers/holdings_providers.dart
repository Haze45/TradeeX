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

class SortedHoldingSymbols {
  final List<String> symbols;

  SortedHoldingSymbols(Iterable<String> symbols)
    : symbols = List.unmodifiable(symbols);

  factory SortedHoldingSymbols.fromPositions(
    List<HoldingPositionEntity> positions,
    HoldingsSortType sortType,
  ) {
    final descending = sortType != HoldingsSortType.symbol;

    final sorted = const SortHoldings().call(
      holdings: positions,
      sortType: sortType,
      descending: descending,
    );

    return SortedHoldingSymbols(sorted.map((holding) => holding.symbol));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SortedHoldingSymbols) return false;
    if (symbols.length != other.symbols.length) return false;

    for (var index = 0; index < symbols.length; index++) {
      if (symbols[index] != other.symbols[index]) return false;
    }

    return true;
  }

  @override
  int get hashCode => Object.hashAll(symbols);
}

/// Emits a new value only when the sorted symbol order changes.
/// Price changes that do not affect ranking won't rebuild the list parent.
final sortedHoldingSymbolsProvider =
    Provider.family<AsyncValue<SortedHoldingSymbols>, HoldingsSortType>((
      ref,
      sortType,
    ) {
      return ref.watch(
        holdingsProvider.select(
          (asyncValue) => asyncValue.whenData(
            (positions) =>
                SortedHoldingSymbols.fromPositions(positions, sortType),
          ),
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
