import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';

class MarketStockRow extends ConsumerWidget {
  final String symbol;
  final String companyName;
  final VoidCallback onTap;

  const MarketStockRow({
    super.key,
    required this.symbol,
    required this.companyName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceAsync = ref.watch(marketPriceProvider(symbol));

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      companyName,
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
              Expanded(
                flex: 4,
                child: priceAsync.when(
                  loading: () => const Text(
                    'Loading…',
                    textAlign: TextAlign.end,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  error: (_, _) => const Text(
                    'Unavailable',
                    textAlign: TextAlign.end,
                    style: TextStyle(color: AppColors.negative, fontSize: 11),
                  ),
                  data: (price) => _LivePrice(price: price),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LivePrice extends StatelessWidget {
  final MarketPriceEntity price;

  const _LivePrice({required this.price});

  @override
  Widget build(BuildContext context) {
    final color = price.isPositive
        ? AppColors.positive
        : price.isNegative
        ? AppColors.negative
        : AppColors.textPrimary;

    final flashColor = price.tickMovedUp
        ? AppColors.positive.withValues(alpha: 0.18)
        : price.tickMovedDown
        ? AppColors.negative.withValues(alpha: 0.18)
        : AppColors.surface;

    final sign = price.isPositive
        ? '+'
        : price.isNegative
        ? '-'
        : '';

    return TweenAnimationBuilder<Color?>(
      key: ValueKey(price.updatedAt.microsecondsSinceEpoch),
      tween: ColorTween(begin: flashColor, end: AppColors.surface),
      duration: const Duration(milliseconds: 350),
      builder: (context, backgroundColor, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            MoneyFormatter.formatPaise(price.lastPricePaise),
            textAlign: TextAlign.end,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$sign${MoneyFormatter.formatPaise(price.changePaise.abs(), symbol: '')} '
            '($sign${price.changePercentage.abs().toStringAsFixed(2)}%)',
            textAlign: TextAlign.end,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
