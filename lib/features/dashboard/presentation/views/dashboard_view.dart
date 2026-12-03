import 'package:flutter/material.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/holdings/presentation/views/holdings_view.dart';
import 'package:trade_x/features/market/presentation/views/market_view.dart';
import 'package:trade_x/features/trading/presentation/views/order_history_view.dart';
import 'package:trade_x/features/watchlist/presentation/views/watchlist_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  int _selectedIndex = 0;

  final List<Widget> _sections = const [
    MarketView(showAppBar: false),
    WatchlistView(showAppBar: false),
    HoldingsView(showAppBar: false),
    OrderHistoryView(showAppBar: false),
  ];

  final List<_DashboardTab> _tabs = const [
    _DashboardTab(label: 'Market', icon: Icons.show_chart),
    _DashboardTab(label: 'Watchlists', icon: Icons.visibility_outlined),
    _DashboardTab(
      label: 'Holdings',
      icon: Icons.account_balance_wallet_outlined,
    ),
    _DashboardTab(label: 'Orders', icon: Icons.receipt_long_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF050E26),
                border: Border.all(color: AppColors.positive, width: 1.5),
              ),
              child: ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Image.asset(
                    'assets/branding/tradex_app_icon_1024.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.show_chart,
                        color: AppColors.positive,
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              AppConstants.appName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
      ),

      body: SafeArea(
        child: Column(
          children: [
            _buildFilterChips(),
            const SizedBox(height: 8),
            Expanded(
              child: IndexedStack(index: _selectedIndex, children: _sections),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final tab = _tabs[index];
          final isSelected = _selectedIndex == index;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              selected: isSelected,
              showCheckmark: false,
              avatar: Icon(
                tab.icon,
                size: 17,
                color: isSelected
                    ? AppColors.background
                    : AppColors.textSecondary,
              ),
              label: Text(tab.label),
              labelStyle: TextStyle(
                color: isSelected
                    ? AppColors.background
                    : AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.positive,
              side: BorderSide(
                color: isSelected ? AppColors.positive : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              onSelected: (_) {
                setState(() {
                  _selectedIndex = index;
                });
              },
            ),
          );
        }),
      ),
    );
  }
}

class _DashboardTab {
  final String label;
  final IconData icon;

  const _DashboardTab({required this.label, required this.icon});
}
