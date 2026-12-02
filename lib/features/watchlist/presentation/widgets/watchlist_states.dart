import 'package:flutter/material.dart';

import 'package:trade_x/core/theme/app_theme.dart';

class EmptyWatchlistsState extends StatelessWidget {
  final VoidCallback onCreate;

  const EmptyWatchlistsState({super.key, required this.onCreate});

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

class EmptyStocksState extends StatelessWidget {
  final VoidCallback onAdd;

  const EmptyStocksState({super.key, required this.onAdd});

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

class WatchlistErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const WatchlistErrorState({super.key, required this.onRetry});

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
