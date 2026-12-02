import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            const Text(
              'Welcome to TradePro',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Explore live market prices, manage your watchlists, '
              'track your investments and place trades from one place.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            _DashboardNavigationCard(
              icon: Icons.show_chart,
              title: 'Live Market',
              description: 'View live prices and daily changes for all 10 supported stocks.',
              onTap: () => context.push('/market'),
            ),
            const SizedBox(height: 14),
            _DashboardNavigationCard(
              icon: Icons.visibility_outlined,
              title: 'My Watchlists',
              description: 'Track live prices and daily changes for your favourite stocks.',
              onTap: () => context.push('/watchlists'),
            ),
            const SizedBox(height: 14),
            _DashboardNavigationCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'My Holdings',
              description:
                  'View your investments, current value and profit or loss.',
              onTap: () => context.push('/holdings'),
            ),
            const SizedBox(height: 14),
            _DashboardNavigationCard(
              icon: Icons.receipt_long_outlined,
              title: 'Order History',
              description: 'Review your previous Buy and Sell orders.',
              onTap: () => context.push('/orders'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardNavigationCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _DashboardNavigationCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 25),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
