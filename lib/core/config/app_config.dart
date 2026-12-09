import '../money/money.dart';

abstract final class AppConfig {
  static const double defaultTicksPerSecondPerStock = 2;

  static const List<double> tickRatePresets = [0.5, 1, 2, 5, 10, 20];

  static const Duration minFeedTimerPeriod = Duration(milliseconds: 16);

  static const int priceTickSizePaise = 5;

  static const Money startingBalance = Money.rupees(1000000);

  static const int maxOrderQuantity = 100000;

  static const int maxWatchlists = 10;
  static const int maxWatchlistNameLength = 24;
}
