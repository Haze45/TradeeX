import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trade_x/core/constants/stock_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';
import 'package:trade_x/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_selector.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_states.dart';
import 'package:trade_x/features/watchlist/presentation/widgets/watchlist_stock_list.dart';

class WatchlistView extends ConsumerStatefulWidget {
  const WatchlistView({super.key});

  @override
  ConsumerState<WatchlistView> createState() => _WatchlistViewState();
}

class _WatchlistViewState extends ConsumerState<WatchlistView> {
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
    );
  }

  Future<void> _runMutation(Future<void> Function() operation) async {
    if (_isMutating) return;

    setState(() => _isMutating = true);

    try {
      await operation();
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
        title: const Text('My Watchlists'),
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
        error: (error, stackTrace) => WatchlistErrorState(
          onRetry: () {
            ref.read(watchlistsProvider.notifier).refresh();
          },
        ),
        data: (watchlists) {
          final selected = _selectedWatchlist(watchlists);

          if (selected == null) {
            return EmptyWatchlistsState(onCreate: _createWatchlist);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WatchlistSelector(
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
                child: MarketSectionHeader(),
              ),
              Expanded(
                child: selected.isEmpty
                    ? EmptyStocksState(onAdd: () => _addStock(selected))
                    : WatchlistStockList(
                        watchlist: selected,
                        isMutating: _isMutating,
                        onAdd: () => _addStock(selected),
                        onRemove: (symbol) {
                          _removeStock(selected, symbol);
                        },
                        onReorder: (oldIndex, newIndex) {
                          _reorderStock(selected, oldIndex, newIndex);
                        },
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
