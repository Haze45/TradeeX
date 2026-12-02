class AppConstants {
  AppConstants._();

  static const String appName = 'TradePro';

  static const String currencySymbol = '₹';

  // Initial wallet: ₹5,00,000
  static const int initialWalletBalancePaise = 50000000;

  // Market feed configuration
  static const int normalTicksPerSecondPerStock = 1;
  static const int stressTicksPerSecondPerStock = 5;

  // UI
  static const double defaultPadding = 16.0;
  static const double cardRadius = 14.0;

  // Hive box names
  static const String watchlistsBox = 'watchlistsBox';
  static const String portfolioBox = 'portfolioBox';
  static const String ordersBox = 'ordersBox';
  static const String settingsBox = 'settingsBox';
}
