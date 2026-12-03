import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/market/data/datasources/market_feed_config.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/market/presentation/widgets/market_stock_row.dart';

class MarketView extends StatelessWidget {
  final bool showAppBar;

  const MarketView({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    const stocks = StockConstants.stocks;

    return Scaffold(
      appBar: showAppBar ? AppBar(title: const Text('Market')) : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.positive.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.show_chart,
                        color: AppColors.positive,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Live market',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '10 supported stocks · Mock live feed',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.circle,
                      color: AppColors.positive,
                      size: 9,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: AppColors.positive,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: FeedRateControl(),
            ),

            const SizedBox(height: 16),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      'STOCK',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      'LTP / CHANGE',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  SizedBox(width: 28),
                ],
              ),
            ),

            const Divider(height: 1),

            Expanded(
              child: ListView.builder(
                itemCount: stocks.length,
                itemBuilder: (context, index) {
                  final stock = stocks[index];

                  return MarketStockRow(
                    key: ValueKey(stock.symbol),
                    symbol: stock.symbol,
                    companyName: stock.companyName,
                    onTap: () => context.push('/trade/${stock.symbol}'),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeedRateControl extends ConsumerStatefulWidget {
  const FeedRateControl({super.key});

  @override
  ConsumerState<FeedRateControl> createState() => _FeedRateControlState();
}

class _FeedRateControlState extends ConsumerState<FeedRateControl> {
  int? _selectedRate;

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(marketRepositoryProvider);

    // Read the actual app-wide feed rate when this control is first built.
    _selectedRate ??= repository.ticksPerSecondPerStock;

    final selectedRate = _selectedRate!;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.speed, color: AppColors.accent, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Feed speed',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '$selectedRate tick${selectedRate == 1 ? '' : 's'}/sec/stock',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          Slider(
            value: selectedRate.toDouble(),
            min: MarketFeedConfig.normalTicksPerSecondPerStock.toDouble(),
            max: MarketFeedConfig.maximumTicksPerSecondPerStock.toDouble(),
            divisions:
                MarketFeedConfig.maximumTicksPerSecondPerStock -
                MarketFeedConfig.normalTicksPerSecondPerStock,
            onChanged: (value) {
              setState(() {
                _selectedRate = value.round();
              });
            },
            onChangeEnd: (value) {
              _applyRate(repository.setTicksPerSecondPerStock, value.round());
            },
          ),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    _applyRate(
                      repository.setTicksPerSecondPerStock,
                      MarketFeedConfig.normalTicksPerSecondPerStock,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  child: const Text(
                    'Normal · 1x',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    _applyRate(
                      repository.setTicksPerSecondPerStock,
                      MarketFeedConfig.stressTicksPerSecondPerStock,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.positive,
                    side: const BorderSide(color: AppColors.positive),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  child: const Text(
                    'Stress · 5x',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            'Approximately ${selectedRate * StockConstants.stocks.length} '
            'price updates per second across all stocks.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  void _applyRate(void Function(int) setFeedRate, int rate) {
    setFeedRate(rate);

    setState(() {
      _selectedRate = rate;
    });
  }
}
