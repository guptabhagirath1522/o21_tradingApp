import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';
import '../domain/market_feed.dart';
import '../domain/quote.dart';
import '../domain/stock.dart';

/// Simulated exchange feed producing a mean-reverting random walk per stock.
///
/// * Ticks are spread randomly across symbols, so each symbol averages
///   [ticksPerSecondPerStock] prints per second, arriving irregularly like a
///   real feed rather than in lockstep.
/// * Per-tick volatility is scaled by `1/sqrt(rate)` so prices move at the
///   same pace per second regardless of the configured rate; only the
///   granularity changes.
/// * Prices snap to the 5-paise tick size, mean-revert toward the previous
///   close, and stay within a ±8% band so a long session cannot drift off.
class MockMarketFeed extends MarketFeed {
  MockMarketFeed({
    List<Stock> stocks = StockUniverse.all,
    double ticksPerSecondPerStock = AppConfig.defaultTicksPerSecondPerStock,
    math.Random? random,
    DateTime Function()? clock,
  })  : _stocks = List.unmodifiable(stocks),
        _random = random ?? math.Random(),
        _clock = clock ?? DateTime.now,
        _ticksPerSecondPerStock = _validRate(ticksPerSecondPerStock) {
    for (final stock in _stocks) {
      _prices[stock.symbol] = stock.referencePrice.paise;
      _volatility[stock.symbol] = 0.8 + _random.nextDouble() * 0.6;
    }
  }

  /// Per-second standard deviation of returns (6 basis points).
  static const double _sigmaPerSecond = 0.0006;
  static const double _meanReversion = 0.002;
  static const double _maxDeviation = 0.08;

  final List<Stock> _stocks;
  final math.Random _random;
  final DateTime Function() _clock;
  final Map<String, int> _prices = {};
  final Map<String, double> _volatility = {};
  final StreamController<PriceTick> _controller = StreamController.broadcast(sync: true);

  double _ticksPerSecondPerStock;
  Timer? _timer;
  double _ticksPerTimerFire = 0;
  double _carry = 0;
  bool _disposed = false;

  @override
  List<String> get symbols => [for (final s in _stocks) s.symbol];

  @override
  Money previousClose(String symbol) => StockUniverse.bySymbol(symbol).referencePrice;

  @override
  Stream<PriceTick> get ticks => _controller.stream;

  @override
  bool get isRunning => _timer != null;

  @override
  double get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  @override
  set ticksPerSecondPerStock(double value) {
    final rate = _validRate(value);
    if (rate == _ticksPerSecondPerStock) return;
    _ticksPerSecondPerStock = rate;
    if (isRunning) _startTimer();
    notifyListeners();
  }

  @override
  void start() {
    if (_disposed || isRunning) return;
    _startTimer();
    notifyListeners();
  }

  @override
  void stop() {
    if (!isRunning) return;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    final ticksPerSecond = _ticksPerSecondPerStock * _stocks.length;
    final idealMicros = Duration.microsecondsPerSecond / ticksPerSecond;
    final periodMicros = math.max(idealMicros, AppConfig.minFeedTimerPeriod.inMicroseconds.toDouble());
    _ticksPerTimerFire = ticksPerSecond * periodMicros / Duration.microsecondsPerSecond;
    _carry = 0;
    _timer = Timer.periodic(Duration(microseconds: periodMicros.round()), (_) => _onTimer());
  }

  void _onTimer() {
    _carry += _ticksPerTimerFire;
    while (_carry >= 1) {
      _carry -= 1;
      emitTick();
    }
  }

  /// Emits one tick for [symbol], or for a random symbol when omitted.
  @visibleForTesting
  PriceTick emitTick([String? symbol]) {
    final stock = symbol == null
        ? _stocks[_random.nextInt(_stocks.length)]
        : StockUniverse.bySymbol(symbol);
    final tick = PriceTick(
      symbol: stock.symbol,
      price: Money.paise(_nextPrice(stock)),
      timestamp: _clock(),
    );
    if (!_controller.isClosed) _controller.add(tick);
    return tick;
  }

  int _nextPrice(Stock stock) {
    final current = _prices[stock.symbol]!;
    final anchor = stock.referencePrice.paise;
    final sigma = _sigmaPerSecond * _volatility[stock.symbol]! / math.sqrt(_ticksPerSecondPerStock);
    final reversion = _meanReversion * (anchor - current) / anchor;
    final proposed = current * (1 + reversion + sigma * _gaussian());

    const tick = AppConfig.priceTickSizePaise;
    final lower = math.max((anchor * (1 - _maxDeviation) / tick).ceil(), 1) * tick;
    final upper = (anchor * (1 + _maxDeviation) / tick).floor() * tick;
    final snapped = (proposed / tick).round() * tick;
    final next = math.min(math.max(snapped, lower), upper);
    _prices[stock.symbol] = next;
    return next;
  }

  /// Standard normal sample via the Box–Muller transform.
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1] avoids log(0)
    final u2 = _random.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  static double _validRate(double rate) {
    if (rate.isNaN || rate <= 0 || rate > 1000) {
      throw ArgumentError.value(rate, 'ticksPerSecondPerStock', 'Must be in (0, 1000]');
    }
    return rate;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _controller.close();
    super.dispose();
  }
}
