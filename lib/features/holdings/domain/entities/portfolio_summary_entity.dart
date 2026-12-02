class PortfolioSummaryEntity {
  final int totalInvestedPaise;
  final int currentValuePaise;
  final int totalProfitLossPaise;

  const PortfolioSummaryEntity({
    required this.totalInvestedPaise,
    required this.currentValuePaise,
    required this.totalProfitLossPaise,
  });

  double get profitLossPercentage {
    if (totalInvestedPaise <= 0) return 0;

    return totalProfitLossPaise / totalInvestedPaise * 100;
  }

  bool get isProfit => totalProfitLossPaise > 0;

  bool get isLoss => totalProfitLossPaise < 0;

  bool get isUnchanged => totalProfitLossPaise == 0;
}
