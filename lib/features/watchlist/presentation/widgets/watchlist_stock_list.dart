import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';

class WatchlistStockList extends StatelessWidget {
  final WatchlistEntity watchlist;
  final bool isMutating;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onStockTap;

  const WatchlistStockList({
    super.key,
    required this.watchlist,
    required this.isMutating,
    required this.onAdd,
    required this.onRemove,
    required this.onReorder,
    required this.onStockTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Text(
                '${watchlist.stockSymbols.length} stocks',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: isMutating ? null : onAdd,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add stock'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            buildDefaultDragHandles: false,
            itemCount: watchlist.stockSymbols.length,
            onReorderItem: isMutating
                ? (_, _) {}
                : (oldIndex, newIndex) {
                    onReorder(oldIndex, newIndex);
                  },
            itemBuilder: (context, index) {
              final symbol = watchlist.stockSymbols[index];

              return _LiveStockRow(
                key: ValueKey('${watchlist.id}-$symbol'),
                index: index,
                symbol: symbol,
                isMutating: isMutating,
                onTap: () => onStockTap(symbol),
                onRemove: () => onRemove(symbol),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LiveStockRow extends ConsumerWidget {
  final int index;
  final String symbol;
  final bool isMutating;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _LiveStockRow({
    super.key,
    required this.index,
    required this.symbol,
    required this.isMutating,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceAsync = ref.watch(marketPriceProvider(symbol));

    final stock = StockConstants.stocks.firstWhere(
      (item) => item.symbol == symbol,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;

        final dragHandle = ReorderableDragStartListener(
          index: index,
          child: const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(
              Icons.drag_indicator,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ),
        );

        final menu = PopupMenuButton<String>(
          enabled: !isMutating,
          padding: EdgeInsets.zero,
          iconSize: 20,
          onSelected: (value) {
            if (value == 'remove') onRemove();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'remove',
              child: Text('Remove from watchlist'),
            ),
          ],
        );

        return Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: compact
                  ? Row(
                      children: [
                        dragHandle,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      symbol,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  priceAsync.when(
                                    loading: () => const Text('—'),
                                    error: (_, _) => const Text('—'),
                                    data: (price) => _PriceColumn(price: price),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      stock.companyName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  priceAsync.when(
                                    loading: () => const Text('—'),
                                    error: (_, _) => const Text('—'),
                                    data: (price) =>
                                        _ChangeColumn(price: price),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        menu,
                      ],
                    )
                  : Row(
                      children: [
                        dragHandle,
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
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
                        Expanded(
                          flex: 3,
                          child: priceAsync.when(
                            loading: () =>
                                const Text('—', textAlign: TextAlign.end),
                            error: (_, _) => const Text(
                              'Unavailable',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontSize: 10),
                            ),
                            data: (price) => _PriceColumn(price: price),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: priceAsync.when(
                            loading: () =>
                                const Text('—', textAlign: TextAlign.end),
                            error: (_, _) =>
                                const Text('—', textAlign: TextAlign.end),
                            data: (price) => _ChangeColumn(price: price),
                          ),
                        ),
                        menu,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _PriceColumn extends StatelessWidget {
  final MarketPriceEntity price;

  const _PriceColumn({required this.price});

  @override
  Widget build(BuildContext context) {
    final textColor = price.isPositive
        ? AppColors.positive
        : price.isNegative
        ? AppColors.negative
        : AppColors.textPrimary;

    final flashColor = price.tickMovedUp
        ? AppColors.positive.withValues(alpha: 0.18)
        : price.tickMovedDown
        ? AppColors.negative.withValues(alpha: 0.18)
        : AppColors.surface;

    return TweenAnimationBuilder<Color?>(
      key: ValueKey(price.updatedAt.microsecondsSinceEpoch),
      tween: ColorTween(begin: flashColor, end: AppColors.surface),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      builder: (context, backgroundColor, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(6),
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
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            MoneyFormatter.formatPaise(price.changePaise.abs()),
            style: TextStyle(color: textColor, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _ChangeColumn extends StatelessWidget {
  final MarketPriceEntity price;

  const _ChangeColumn({required this.price});

  @override
  Widget build(BuildContext context) {
    final color = price.isPositive
        ? AppColors.positive
        : price.isNegative
        ? AppColors.negative
        : AppColors.textSecondary;

    final sign = price.isPositive
        ? '+'
        : price.isNegative
        ? '-'
        : '';

    return Text(
      '$sign${price.changePercentage.abs().toStringAsFixed(2)}%',
      textAlign: TextAlign.end,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
    );
  }
}
