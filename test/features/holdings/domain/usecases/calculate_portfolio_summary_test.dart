import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/usecases/calculate_portfolio_summary.dart';

void main() {
  const calculateSummary = CalculatePortfolioSummary();

  group('CalculatePortfolioSummary', () {
    test('calculates aggregate invested value, current value and P&L', () {
      const holdings = [
        HoldingPositionEntity(
          symbol: 'RELIANCE',
          quantity: 10,
          totalInvestedPaise: 140000,
          lastPricePaise: 15000,
        ),
        HoldingPositionEntity(
          symbol: 'TCS',
          quantity: 5,
          totalInvestedPaise: 180000,
          lastPricePaise: 40000,
        ),
      ];

      final summary = calculateSummary.call(holdings);

      expect(summary.totalInvestedPaise, 320000);
      expect(summary.currentValuePaise, 350000);
      expect(summary.totalProfitLossPaise, 30000);
      expect(summary.profitLossPercentage, closeTo(9.375, 0.0001));
      expect(summary.isProfit, isTrue);
    });

    test('calculates aggregate loss correctly', () {
      const holdings = [
        HoldingPositionEntity(
          symbol: 'INFY',
          quantity: 4,
          totalInvestedPaise: 64000,
          lastPricePaise: 15000,
        ),
      ];

      final summary = calculateSummary.call(holdings);

      expect(summary.totalInvestedPaise, 64000);
      expect(summary.currentValuePaise, 60000);
      expect(summary.totalProfitLossPaise, -4000);
      expect(summary.isLoss, isTrue);
    });

    test('returns zero totals for an empty portfolio', () {
      final summary = calculateSummary.call([]);

      expect(summary.totalInvestedPaise, 0);
      expect(summary.currentValuePaise, 0);
      expect(summary.totalProfitLossPaise, 0);
      expect(summary.profitLossPercentage, 0);
      expect(summary.isUnchanged, isTrue);
    });

    test('throws when aggregate values exceed supported integer range', () {
      const holdings = [
        HoldingPositionEntity(
          symbol: 'RELIANCE',
          quantity: 1,
          totalInvestedPaise: 0x7FFFFFFFFFFFFFFF,
          lastPricePaise: 0x7FFFFFFFFFFFFFFF,
        ),
        HoldingPositionEntity(
          symbol: 'TCS',
          quantity: 1,
          totalInvestedPaise: 0x7FFFFFFFFFFFFFFF,
          lastPricePaise: 0x7FFFFFFFFFFFFFFF,
        ),
      ];

      expect(() => calculateSummary.call(holdings), throwsRangeError);
    });
  });
}
