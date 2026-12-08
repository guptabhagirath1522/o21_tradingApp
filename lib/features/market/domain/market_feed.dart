import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import 'quote.dart';

/// A source of streaming trade prices.
///
/// The app depends only on this interface, so the mock implementation could
/// be swapped for a WebSocket-backed one without touching any UI code. It is
/// a [Listenable] so settings UI can react to rate / running changes.
abstract class MarketFeed extends ChangeNotifier {
  /// Symbols this feed publishes.
  List<String> get symbols;

  /// Previous close per symbol, used as the starting quote before any tick.
  Money previousClose(String symbol);

  /// Broadcast stream of individual trade prints.
  Stream<PriceTick> get ticks;

  bool get isRunning;

  /// Average ticks per second emitted for each symbol.
  double get ticksPerSecondPerStock;
  set ticksPerSecondPerStock(double value);

  void start();
  void stop();
}
