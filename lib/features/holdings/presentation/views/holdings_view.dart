import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/holdings/domain/entities/portfolio_summary_entity.dart';
import 'package:trade_x/features/holdings/domain/usecases/sort_holdings.dart';
import 'package:trade_x/features/holdings/presentation/providers/holdings_providers.dart';
import 'package:trade_x/features/holdings/presentation/widgets/holding_row.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';

class HoldingsView extends ConsumerStatefulWidget {
  final bool showAppBar;

  const HoldingsView({super.key, this.showAppBar = true});

  @override
  ConsumerState<HoldingsView> createState() => _HoldingsViewState();
}

class _HoldingsViewState extends ConsumerState<HoldingsView> {
  HoldingsSortType _sortType = HoldingsSortType.profitLoss;

  @override
  Widget build(BuildContext context) {
    final symbolsAsync = ref.watch(sortedHoldingSymbolsProvider(_sortType));

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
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
            )
          : null,
      body: symbolsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          message: 'Unable to load holdings.',
          onRetry: () {
            ref.invalidate(holdingsProvider);
          },
        ),
        data: (sortedSymbols) {
          final symbols = sortedSymbols.symbols;

          if (symbols.isEmpty) {
            return const _EmptyHoldingsView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(holdingsProvider);
              await ref.read(holdingsProvider.future);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: _PortfolioSummarySection()),
                SliverToBoxAdapter(
                  child: _HoldingsHeader(
                    count: symbols.length,
                    sortType: _sortType,
                    onSortChanged: (value) {
                      if (value == null) return;
                      setState(() => _sortType = value);
                    },
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final symbol = symbols[index];

                    return HoldingRow(key: ValueKey(symbol), symbol: symbol);
                  }, childCount: symbols.length),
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

class _PortfolioSummarySection extends ConsumerWidget {
  const _PortfolioSummarySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(portfolioSummaryProvider);
    final portfolioAsync = ref.watch(portfolioProvider);

    return _PortfolioSummaryCard(
      summary: summaryAsync.asData?.value,
      walletBalance: portfolioAsync.asData?.value.wallet.balancePaise,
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

    final pnlSign = pnl > 0
        ? '+'
        : pnl < 0
        ? '-'
        : '';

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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  summary == null
                      ? '—'
                      : MoneyFormatter.formatPaise(summary!.currentValuePaise),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '$pnlSign${MoneyFormatter.formatPaise(pnl.abs())}',
                    style: TextStyle(
                      color: pnlColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (summary != null)
                    Text(
                      '($pnlSign${summary!.profitLossPercentage.abs().toStringAsFixed(2)}%)',
                      style: TextStyle(
                        color: pnlColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const Text(
                    'Unrealized P&L',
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 320;

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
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

class _EmptyHoldingsView extends ConsumerWidget {
  const _EmptyHoldingsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolioAsync = ref.watch(portfolioProvider);
    final walletBalance = portfolioAsync.asData?.value.wallet.balancePaise;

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
                'Available cash: ${MoneyFormatter.formatPaise(walletBalance)}',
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
