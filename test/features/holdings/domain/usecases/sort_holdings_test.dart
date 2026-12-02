import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/usecases/sort_holdings.dart';

void main() {
  const sorter = SortHoldings();

  final holdings = [
    const HoldingPositionEntity(
      symbol: 'TCS',
      quantity: 2,
      totalInvestedPaise: 70000,
      lastPricePaise: 40000,
    ),
    const HoldingPositionEntity(
      symbol: 'INFY',
      quantity: 5,
      totalInvestedPaise: 80000,
      lastPricePaise: 15000,
    ),
    const HoldingPositionEntity(
      symbol: 'RELIANCE',
      quantity: 3,
      totalInvestedPaise: 40000,
      lastPricePaise: 15000,
    ),
  ];

  group('SortHoldings', () {
    test('sorts by profit and loss descending by default', () {
      final result = sorter.call(holdings: holdings);

      expect(result.map((holding) => holding.symbol).toList(), [
        'TCS',
        'RELIANCE',
        'INFY',
      ]);
    });

    test('sorts by profit and loss ascending', () {
      final result = sorter.call(
        holdings: holdings,
        sortType: HoldingsSortType.profitLoss,
        descending: false,
      );

      expect(result.map((holding) => holding.symbol).toList(), [
        'INFY',
        'RELIANCE',
        'TCS',
      ]);
    });

    test('sorts by symbol ascending', () {
      final result = sorter.call(
        holdings: holdings,
        sortType: HoldingsSortType.symbol,
        descending: false,
      );

      expect(result.map((holding) => holding.symbol).toList(), [
        'INFY',
        'RELIANCE',
        'TCS',
      ]);
    });

    test('sorts by current value descending', () {
      final result = sorter.call(
        holdings: holdings,
        sortType: HoldingsSortType.currentValue,
      );

      expect(result.map((holding) => holding.symbol).toList(), [
        'TCS',
        'INFY',
        'RELIANCE',
      ]);
    });

    test('uses symbol as a tie-breaker for equal P&L', () {
      const equalProfitHoldings = [
        HoldingPositionEntity(
          symbol: 'TCS',
          quantity: 1,
          totalInvestedPaise: 10000,
          lastPricePaise: 12000,
        ),
        HoldingPositionEntity(
          symbol: 'INFY',
          quantity: 1,
          totalInvestedPaise: 10000,
          lastPricePaise: 12000,
        ),
      ];

      final result = sorter.call(
        holdings: equalProfitHoldings,
        sortType: HoldingsSortType.profitLoss,
        descending: false,
      );

      expect(result.map((holding) => holding.symbol).toList(), ['INFY', 'TCS']);
    });

    test('does not mutate the original list', () {
      final originalOrder = holdings.map((holding) => holding.symbol).toList();

      sorter.call(
        holdings: holdings,
        sortType: HoldingsSortType.symbol,
        descending: false,
      );

      expect(holdings.map((holding) => holding.symbol).toList(), originalOrder);
    });
  });
}
