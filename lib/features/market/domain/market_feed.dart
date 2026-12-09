import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import 'quote.dart';

abstract class MarketFeed extends ChangeNotifier {
  List<String> get symbols;

  Money previousClose(String symbol);

  Stream<PriceTick> get ticks;

  bool get isRunning;

  double get ticksPerSecondPerStock;
  set ticksPerSecondPerStock(double value);

  void start();
  void stop();
}
