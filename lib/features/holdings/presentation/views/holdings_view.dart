import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/holdings/domain/entities/holding_position_entity.dart';
import 'package:trade_x/features/holdings/domain/entities/portfolio_summary_entity.dart';
import 'package:trade_x/features/holdings/domain/usecases/sort_holdings.dart';
import 'package:trade_x/features/holdings/presentation/providers/holdings_providers.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';

class HoldingsView extends ConsumerStatefulWidget {
  const HoldingsView({super.key});

  @override
  ConsumerState<HoldingsView> createState() => _HoldingsViewState();
}

class _HoldingsViewState extends ConsumerState<HoldingsView> {
  HoldingsSortType _sortType = HoldingsSortType.profitLoss;

  @override
  Widget build(BuildContext context) {
    final holdingsAsync = ref.watch(sortedHoldingsProvider(_sortType));
    final summaryAsync = ref.watch(portfolioSummaryProvider);
    final portfolioAsync = ref.watch(portfolioProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Holdings'),
        actions: [
          IconButton(
            tooltip: 'Refresh holdings',
            onPressed: () {
              ref.invalidate(holdingsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: holdingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          message: 'Unable to load holdings.',
          onRetry: () {
            ref.invalidate(holdingsProvider);
          },
        ),
        data: (holdings) {
          if (holdings.isEmpty) {
            return _EmptyHoldingsView(
              walletBalance: portfolioAsync.asData?.value.wallet.balancePaise,
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(holdingsProvider);
              await ref.read(holdingsProvider.future);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _PortfolioSummaryCard(
                    summary: summaryAsync.asData?.value,
                    walletBalance:
                        portfolioAsync.asData?.value.wallet.balancePaise,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _HoldingsHeader(
                    count: holdings.length,
                    sortType: _sortType,
                    onSortChanged: (value) {
                      if (value == null) return;
                      setState(() => _sortType = value);
                    },
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final holding = holdings[index];

                    return _HoldingRow(
                      key: ValueKey(holding.symbol),
                      holding: holding,
                      onTap: () {
                        context.push('/trade/${holding.symbol}');
                      },
                    );
                  }, childCount: holdings.length),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PortfolioSummaryCard extends StatelessWidget {
  final PortfolioSummaryEntity? summary;
  final int? walletBalance;

  const _PortfolioSummaryCard({
    required this.summary,
    required this.walletBalance,
  });

  @override
  Widget build(BuildContext context) {
    final pnl = summary?.totalProfitLossPaise ?? 0;
    final pnlColor = pnl > 0
        ? AppColors.positive
        : pnl < 0
        ? AppColors.negative
        : AppColors.textSecondary;

    final pnlSign = pnl > 0 ? '+' : '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Portfolio overview',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                summary == null
                    ? '—'
                    : MoneyFormatter.formatPaise(summary!.currentValuePaise),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    '$pnlSign${MoneyFormatter.formatPaise(pnl)}',
                    style: TextStyle(
                      color: pnlColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (summary != null)
                    Text(
                      '($pnlSign${summary!.profitLossPercentage.toStringAsFixed(2)}%)',
                      style: TextStyle(
                        color: pnlColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const Text(
                    '  Unrealized P&L',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 12),
              _SummaryLine(
                label: 'Total invested',
                value: summary == null
                    ? '—'
                    : MoneyFormatter.formatPaise(summary!.totalInvestedPaise),
              ),
              const SizedBox(height: 12),
              _SummaryLine(
                label: 'Current value',
                value: summary == null
                    ? '—'
                    : MoneyFormatter.formatPaise(summary!.currentValuePaise),
              ),
              const SizedBox(height: 12),
              _SummaryLine(
                label: 'Available cash',
                value: walletBalance == null
                    ? '—'
                    : MoneyFormatter.formatPaise(walletBalance!),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _HoldingsHeader extends StatelessWidget {
  final int count;
  final HoldingsSortType sortType;
  final ValueChanged<HoldingsSortType?> onSortChanged;

  const _HoldingsHeader({
    required this.count,
    required this.sortType,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Positions ($count)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const Text(
            'Sort:',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(width: 8),
          DropdownButton<HoldingsSortType>(
            value: sortType,
            underline: const SizedBox.shrink(),
            dropdownColor: AppColors.surface,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
            items: const [
              DropdownMenuItem(
                value: HoldingsSortType.profitLoss,
                child: Text('P&L'),
              ),
              DropdownMenuItem(
                value: HoldingsSortType.symbol,
                child: Text('Symbol'),
              ),
              DropdownMenuItem(
                value: HoldingsSortType.currentValue,
                child: Text('Value'),
              ),
            ],
            onChanged: onSortChanged,
          ),
        ],
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  final HoldingPositionEntity holding;
  final VoidCallback onTap;

  const _HoldingRow({super.key, required this.holding, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final stock = StockConstants.stocks.firstWhere(
      (item) => item.symbol == holding.symbol,
    );

    final pnl = holding.profitLossPaise;
    final pnlColor = pnl > 0
        ? AppColors.positive
        : pnl < 0
        ? AppColors.negative
        : AppColors.textSecondary;

    final pnlSign = pnl > 0 ? '+' : '';

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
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
                          holding.symbol,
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
                        MoneyFormatter.formatPaise(holding.currentValuePaise),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$pnlSign${MoneyFormatter.formatPaise(pnl)}',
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
              Row(
                children: [
                  _Metric(label: 'Qty', value: '${holding.quantity}'),
                  _Metric(
                    label: 'Avg. cost',
                    value: MoneyFormatter.formatPaise(holding.averageCostPaise),
                  ),
                  _Metric(
                    label: 'LTP',
                    value: MoneyFormatter.formatPaise(holding.lastPricePaise),
                  ),
                  _Metric(
                    label: 'P&L %',
                    value:
                        '$pnlSign${holding.profitLossPercentage.toStringAsFixed(2)}%',
                    valueColor: pnlColor,
                    alignEnd: true,
                  ),
                ],
              ),
            ],
          ),
        ),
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

class _EmptyHoldingsView extends StatelessWidget {
  final int? walletBalance;

  const _EmptyHoldingsView({required this.walletBalance});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 56,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No holdings yet',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your purchased stocks will appear here. '
              'Open a watchlist and place your first Buy order.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            if (walletBalance != null) ...[
              const SizedBox(height: 18),
              Text(
                'Available cash: ${MoneyFormatter.formatPaise(walletBalance!)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.negative,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
