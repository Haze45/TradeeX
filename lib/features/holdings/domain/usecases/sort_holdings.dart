import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';

enum HoldingsSortType { profitLoss, symbol, currentValue }

class SortHoldings {
  const SortHoldings();

  List<HoldingPositionEntity> call({
    required List<HoldingPositionEntity> holdings,
    HoldingsSortType sortType = HoldingsSortType.profitLoss,
    bool descending = true,
  }) {
    final result = List<HoldingPositionEntity>.of(holdings);

    result.sort((a, b) {
      final comparison = switch (sortType) {
        HoldingsSortType.profitLoss => a.profitLossPaise.compareTo(
          b.profitLossPaise,
        ),
        HoldingsSortType.symbol => a.symbol.compareTo(b.symbol),
        HoldingsSortType.currentValue => a.currentValuePaise.compareTo(
          b.currentValuePaise,
        ),
      };

      // Use symbol as a stable tie-breaker for equal numeric values.
      final resolvedComparison = comparison == 0
          ? a.symbol.compareTo(b.symbol)
          : comparison;

      return descending ? -resolvedComparison : resolvedComparison;
    });

    return result;
  }
}
