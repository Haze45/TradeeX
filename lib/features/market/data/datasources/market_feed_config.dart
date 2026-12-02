import 'package:trade_x/core/constants/app_constants.dart';

class MarketFeedConfig {
  MarketFeedConfig._();

  static const int normalTicksPerSecondPerStock =
      AppConstants.normalTicksPerSecondPerStock;

  static const int stressTicksPerSecondPerStock =
      AppConstants.stressTicksPerSecondPerStock;

  static const int maximumTicksPerSecondPerStock = 20;
}
