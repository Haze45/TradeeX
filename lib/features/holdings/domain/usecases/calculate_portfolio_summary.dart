import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/entities/portfolio_summary_entity.dart';

class CalculatePortfolioSummary {
  const CalculatePortfolioSummary();

  PortfolioSummaryEntity call(List<HoldingPositionEntity> holdings) {
    var invested = BigInt.zero;
    var current = BigInt.zero;

    for (final holding in holdings) {
      invested += BigInt.from(holding.investedValuePaise);
      current += BigInt.from(holding.currentValuePaise);
    }

    final profitLoss = current - invested;

    const maxInt = 0x7FFFFFFFFFFFFFFF;

    if (invested > BigInt.from(maxInt) ||
        current > BigInt.from(maxInt) ||
        profitLoss.abs() > BigInt.from(maxInt)) {
      throw RangeError(
        'Portfolio summary exceeds the supported monetary range.',
      );
    }

    return PortfolioSummaryEntity(
      totalInvestedPaise: invested.toInt(),
      currentValuePaise: current.toInt(),
      totalProfitLossPaise: profitLoss.toInt(),
    );
  }
}
