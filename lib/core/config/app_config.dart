import '../money/money.dart';

/// App-wide tunables. Anything a reviewer might want to tweak lives here.
abstract final class AppConfig {
  /// Default mock-feed rate. Can be changed at runtime from Feed settings.
  static const double defaultTicksPerSecondPerStock = 2;

  /// Rates offered in Feed settings; 5+ per stock is the stress range.
  static const List<double> tickRatePresets = [0.5, 1, 2, 5, 10, 20];

  /// Minimum gap between feed timer callbacks. At high rates the feed emits
  /// several ticks per callback instead of scheduling sub-frame timers.
  static const Duration minFeedTimerPeriod = Duration(milliseconds: 16);

  /// NSE equity tick size: every price is a multiple of 5 paise.
  static const int priceTickSizePaise = 5;

  /// Opening wallet balance for a fresh install (₹10,00,000).
  static const Money startingBalance = Money.rupees(1000000);

  /// Upper bound per order; keeps values far from integer limits.
  static const int maxOrderQuantity = 100000;

  static const int maxWatchlists = 10;
  static const int maxWatchlistNameLength = 24;
}
