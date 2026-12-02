import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';

void main() {
  group('HoldingPositionEntity', () {
    test('calculates current market value in paise', () {
      const holding = HoldingPositionEntity(
        symbol: 'RELIANCE',
        quantity: 10,
        totalInvestedPaise: 140000,
        lastPricePaise: 15000,
      );

      expect(holding.currentValuePaise, 150000);
    });

    test('calculates profit and loss correctly', () {
      const holding = HoldingPositionEntity(
        symbol: 'TCS',
        quantity: 5,
        totalInvestedPaise: 180000,
        lastPricePaise: 40000,
      );

      expect(holding.currentValuePaise, 200000);
      expect(holding.profitLossPaise, 20000);
      expect(holding.profitLossPercentage, closeTo(11.1111, 0.001));
      expect(holding.isProfit, isTrue);
      expect(holding.isLoss, isFalse);
    });

    test('calculates loss correctly', () {
      const holding = HoldingPositionEntity(
        symbol: 'INFY',
        quantity: 4,
        totalInvestedPaise: 64000,
        lastPricePaise: 15000,
      );

      expect(holding.currentValuePaise, 60000);
      expect(holding.profitLossPaise, -4000);
      expect(holding.isLoss, isTrue);
    });

    test('calculates rounded average cost for display', () {
      const holding = HoldingPositionEntity(
        symbol: 'SBIN',
        quantity: 3,
        totalInvestedPaise: 10000,
        lastPricePaise: 4000,
      );

      expect(holding.averageCostPaise, 3333);
    });

    test('returns zero percentage for zero invested value', () {
      const holding = HoldingPositionEntity(
        symbol: 'ITC',
        quantity: 0,
        totalInvestedPaise: 0,
        lastPricePaise: 4500,
      );

      expect(holding.profitLossPercentage, 0);
      expect(holding.isUnchanged, isTrue);
    });

    test('throws when current value exceeds supported integer range', () {
      const holding = HoldingPositionEntity(
        symbol: 'RELIANCE',
        quantity: 2,
        totalInvestedPaise: 100,
        lastPricePaise: 0x7FFFFFFFFFFFFFFF,
      );

      expect(() => holding.currentValuePaise, throwsRangeError);
    });
  });
}
