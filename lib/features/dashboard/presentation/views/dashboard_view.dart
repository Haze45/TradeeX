import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/presentation/providers/watchlist_providers.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  String? _selectedWatchlistId;
  bool _isMutating = false;

  WatchlistEntity? _selectedWatchlist(List<WatchlistEntity> watchlists) {
    if (watchlists.isEmpty) return null;

    for (final watchlist in watchlists) {
      if (watchlist.id == _selectedWatchlistId) {
        return watchlist;
      }
    }

    return watchlists.first;
  }

  Future<void> _createWatchlist() async {
    final name = await _showNameDialog(
      title: 'Create watchlist',
      hint: 'e.g. Long-term investments',
      actionLabel: 'Create',
    );

    if (name == null || name.trim().isEmpty) return;

    await _runMutation(
      () => ref.read(watchlistsProvider.notifier).createWatchlist(name),
    );
  }

  Future<void> _renameWatchlist(WatchlistEntity watchlist) async {
    final name = await _showNameDialog(
      title: 'Rename watchlist',
      hint: 'Enter a new name',
      initialValue: watchlist.name,
      actionLabel: 'Save',
    );

    if (name == null || name.trim().isEmpty) return;

    await _runMutation(
      () => ref
          .read(watchlistsProvider.notifier)
          .renameWatchlist(id: watchlist.id, newName: name),
    );
  }

  Future<String?> _showNameDialog({
    required String title,
    required String hint,
    required String actionLabel,
    String initialValue = '',
  }) async {
    final controller = TextEditingController(text: initialValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(hintText: hint),
            onSubmitted: (value) {
              Navigator.of(dialogContext).pop(value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(controller.text);
              },
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _deleteWatchlist(WatchlistEntity watchlist) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text(
          '“${watchlist.name}” and its stock list will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.negative),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _runMutation(
      () => ref.read(watchlistsProvider.notifier).deleteWatchlist(watchlist.id),
    );

    if (mounted && _selectedWatchlistId == watchlist.id) {
      setState(() => _selectedWatchlistId = null);
    }
  }

  Future<void> _addStock(WatchlistEntity watchlist) async {
    final availableStocks = StockConstants.stocks
        .where((stock) => !watchlist.containsStock(stock.symbol))
        .toList();

    if (availableStocks.isEmpty) {
      _showMessage('All available stocks are already in this watchlist.');
      return;
    }

    final selectedSymbol = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 20),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add a stock',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: availableStocks.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final stock = availableStocks[index];

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          stock.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          stock.companyName,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline,
                          color: AppColors.primary,
                        ),
                        onTap: () {
                          Navigator.of(sheetContext).pop(stock.symbol);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedSymbol == null) return;

    await _runMutation(
      () => ref
          .read(watchlistsProvider.notifier)
          .addStock(watchlistId: watchlist.id, symbol: selectedSymbol),
    );
  }

  Future<void> _removeStock(WatchlistEntity watchlist, String symbol) async {
    await _runMutation(
      () => ref
          .read(watchlistsProvider.notifier)
          .removeStock(watchlistId: watchlist.id, symbol: symbol),
    );
  }

  Future<void> _reorderStock(
    WatchlistEntity watchlist,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;

    await _runMutation(
      () => ref
          .read(watchlistsProvider.notifier)
          .reorderStocks(
            watchlistId: watchlist.id,
            oldIndex: oldIndex,
            newIndex: newIndex,
          ),
      showSuccess: false,
    );
  }

  Future<void> _runMutation(
    Future<void> Function() operation, {
    bool showSuccess = false,
  }) async {
    if (_isMutating) return;

    setState(() => _isMutating = true);

    try {
      await operation();

      if (mounted && showSuccess) {
        _showMessage('Updated successfully.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(_friendlyError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  String _friendlyError(Object error) {
    final message = error.toString();

    if (message.contains('already exists')) {
      return 'A watchlist with this name already exists.';
    }
    if (message.contains('already in the watchlist')) {
      return 'This stock is already in the watchlist.';
    }
    if (message.contains('cannot be empty')) {
      return 'Please enter a valid name.';
    }

    return 'Could not complete the action. Please try again.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final watchlistsAsync = ref.watch(watchlistsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'My holdings',
            onPressed: () => context.push('/holdings'),
            icon: const Icon(Icons.account_balance_wallet_outlined),
          ),
          IconButton(
            tooltip: 'Order history',
            onPressed: () => context.push('/orders'),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            tooltip: 'Create watchlist',
            onPressed: _isMutating ? null : _createWatchlist,
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: watchlistsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorState(
          onRetry: () => ref.read(watchlistsProvider.notifier).refresh(),
        ),
        data: (watchlists) {
          final selected = _selectedWatchlist(watchlists);

          if (selected == null) {
            return _EmptyWatchlistsState(onCreate: _createWatchlist);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WatchlistSelector(
                watchlists: watchlists,
                selected: selected,
                onSelected: (watchlist) {
                  setState(() {
                    _selectedWatchlistId = watchlist.id;
                  });
                },
                onCreate: _createWatchlist,
                onRename: () => _renameWatchlist(selected),
                onDelete: () => _deleteWatchlist(selected),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _MarketSectionHeader(),
              ),
              Expanded(
                child: selected.isEmpty
                    ? _EmptyStocksState(onAdd: () => _addStock(selected))
                    : _WatchlistStockList(
                        watchlist: selected,
                        isMutating: _isMutating,
                        onAdd: () => _addStock(selected),
                        onRemove: (symbol) => _removeStock(selected, symbol),
                        onReorder: (oldIndex, newIndex) =>
                            _reorderStock(selected, oldIndex, newIndex),
                        onStockTap: (symbol) {
                          context.push('/trade/$symbol');
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WatchlistSelector extends StatelessWidget {
  final List<WatchlistEntity> watchlists;
  final WatchlistEntity selected;
  final ValueChanged<WatchlistEntity> onSelected;
  final VoidCallback onCreate;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _WatchlistSelector({
    required this.watchlists,
    required this.selected,
    required this.onSelected,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selected.id,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                items: watchlists.map((watchlist) {
                  return DropdownMenuItem<String>(
                    value: watchlist.id,
                    child: Text(
                      watchlist.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id == null) return;

                  for (final watchlist in watchlists) {
                    if (watchlist.id == id) {
                      onSelected(watchlist);
                      break;
                    }
                  }
                },
              ),
            ),
          ),
          IconButton(
            tooltip: 'Create watchlist',
            onPressed: onCreate,
            icon: const Icon(Icons.add_circle_outline),
          ),
          PopupMenuButton<String>(
            tooltip: 'Watchlist options',
            onSelected: (value) {
              if (value == 'rename') onRename();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rename'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Delete'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketSectionHeader extends StatelessWidget {
  const _MarketSectionHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Text(
            'Stocks',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        Text(
          'LTP',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        SizedBox(width: 86),
        Text(
          'Change',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        SizedBox(width: 8),
      ],
    );
  }
}

class _WatchlistStockList extends StatelessWidget {
  final WatchlistEntity watchlist;
  final bool isMutating;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onStockTap;

  const _WatchlistStockList({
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

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(
                    Icons.drag_indicator,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ),
              ),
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
                  loading: () => const Text('—', textAlign: TextAlign.end),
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
                  loading: () => const Text('—', textAlign: TextAlign.end),
                  error: (_, _) => const Text('—', textAlign: TextAlign.end),
                  data: (price) => _ChangeColumn(price: price),
                ),
              ),
              PopupMenuButton<String>(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceColumn extends StatelessWidget {
  final MarketPriceEntity price;

  const _PriceColumn({required this.price});

  @override
  Widget build(BuildContext context) {
    final color = price.isPositive
        ? AppColors.positive
        : price.isNegative
        ? AppColors.negative
        : AppColors.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          MoneyFormatter.formatPaise(price.lastPricePaise),
          textAlign: TextAlign.end,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '₹${(price.changePaise.abs() / 100).toStringAsFixed(2)}',
          style: TextStyle(color: color, fontSize: 10),
        ),
      ],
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

class _EmptyWatchlistsState extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyWatchlistsState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: Icons.bookmarks_outlined,
      title: 'No watchlists yet',
      message: 'Create a watchlist to keep your favourite stocks together.',
      buttonLabel: 'Create watchlist',
      onPressed: onCreate,
    );
  }
}

class _EmptyStocksState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyStocksState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      icon: Icons.show_chart_rounded,
      title: 'Your watchlist is empty',
      message: 'Add stocks to see their live prices and daily changes here.',
      buttonLabel: 'Add your first stock',
      onPressed: onAdd,
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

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
            const Text(
              'Could not load your watchlists.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
