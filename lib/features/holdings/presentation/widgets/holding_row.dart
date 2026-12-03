import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';

class HoldingRow extends ConsumerWidget {
  final String symbol;

  const HoldingRow({super.key, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holding = ref.watch(
      portfolioProvider.select(
        (asyncValue) => asyncValue.asData?.value.getHolding(symbol),
      ),
    );

    final priceAsync = ref.watch(marketPriceProvider(symbol));

    if (holding == null) {
      return const SizedBox.shrink();
    }

    final price = priceAsync.asData?.value;

    if (price == null) {
      return _LoadingHoldingRow(symbol: symbol);
    }

    final position = HoldingPositionEntity(
      symbol: holding.symbol,
      quantity: holding.quantity,
      totalInvestedPaise: holding.totalInvestedPaise,
      lastPricePaise: price.lastPricePaise,
    );

    final stock = StockConstants.stocks.firstWhere(
      (item) => item.symbol == symbol,
    );

    final pnl = position.profitLossPaise;
    final pnlColor = pnl > 0
        ? AppColors.positive
        : pnl < 0
        ? AppColors.negative
        : AppColors.textSecondary;

    final pnlSign = pnl > 0
        ? '+'
        : pnl < 0
        ? '-'
        : '';

    final flashColor = price.tickMovedUp
        ? AppColors.positive.withValues(alpha: 0.14)
        : price.tickMovedDown
        ? AppColors.negative.withValues(alpha: 0.14)
        : AppColors.surface;

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: () => context.push('/trade/$symbol'),
        child: TweenAnimationBuilder<Color?>(
          key: ValueKey(price.updatedAt.microsecondsSinceEpoch),
          tween: ColorTween(begin: flashColor, end: AppColors.surface),
          duration: const Duration(milliseconds: 350),
          builder: (context, backgroundColor, child) {
            return Container(color: backgroundColor, child: child);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            symbol,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            stock.companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          MoneyFormatter.formatPaise(
                            position.currentValuePaise,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$pnlSign${MoneyFormatter.formatPaise(pnl.abs())}',
                          style: TextStyle(
                            color: pnlColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 360;

                    final metrics = [
                      _Metric(label: 'Qty', value: '${position.quantity}'),
                      _Metric(
                        label: 'Avg. cost',
                        value: MoneyFormatter.formatPaise(
                          position.averageCostPaise,
                        ),
                      ),
                      _Metric(
                        label: 'LTP',
                        value: MoneyFormatter.formatPaise(
                          position.lastPricePaise,
                        ),
                      ),
                      _Metric(
                        label: 'P&L %',
                        value:
                            '$pnlSign${position.profitLossPercentage.abs().toStringAsFixed(2)}%',
                        valueColor: pnlColor,
                      ),
                    ];

                    if (compact) {
                      return Wrap(
                        spacing: 8,
                        runSpacing: 12,
                        children: metrics.map((metric) {
                          return SizedBox(
                            width: (constraints.maxWidth - 8) / 2,
                            child: metric,
                          );
                        }).toList(),
                      );
                    }

                    return Row(children: metrics);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingHoldingRow extends StatelessWidget {
  final String symbol;

  const _LoadingHoldingRow({required this.symbol});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Text(
              symbol,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  const _Metric({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: alignEnd
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
