import 'dart:collection';
import 'dart:math' as math;

import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';

class OhlcCandle {
  const OhlcCandle({
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  final Money open;
  final Money high;
  final Money low;
  final Money close;

  bool get isBullish => close >= open;
}

class SymbolPriceHistory {
  SymbolPriceHistory._(this._points, this._candles);

  static const int maxPoints = 48;
  static const int maxCandles = 24;
  static const int _ticksPerCandle = 5;

  final ListQueue<Money> _points;
  final ListQueue<OhlcCandle> _candles;
  int _ticksInCurrentCandle = 0;

  factory SymbolPriceHistory.seeded(Money anchor, int seed) {
    final rng = math.Random(seed);
    final tick = AppConfig.priceTickSizePaise;
    final anchorPaise = anchor.paise;

    final closes = List<int>.filled(maxCandles - 1, anchorPaise);
    var price = anchorPaise;
    for (var i = closes.length - 1; i >= 0; i--) {
      closes[i] = price;
      final stepTicks = rng.nextInt(15) - 7; // -7..+7 ticks
      final drift = ((anchorPaise - price) * 0.15).round();
      final candidate = price - stepTicks * tick + drift;
      final snapped = ((candidate / tick).round() * tick).clamp(
        (anchorPaise * 0.96).round(),
        (anchorPaise * 1.04).round(),
      );
      price = snapped;
    }

    final candles = ListQueue<OhlcCandle>(maxCandles);
    final points = ListQueue<Money>(maxPoints);
    var prevClose = closes.first;
    for (final closePaise in closes) {
      final openPaise = prevClose;
      final hiBase = math.max(openPaise, closePaise);
      final loBase = math.min(openPaise, closePaise);
      final highPaise = hiBase + (rng.nextInt(5) + 1) * tick;
      final lowPaise = math.max(tick, loBase - (rng.nextInt(5) + 1) * tick);
      candles.add(OhlcCandle(
        open: Money.paise(openPaise),
        high: Money.paise(highPaise),
        low: Money.paise(lowPaise),
        close: Money.paise(closePaise),
      ));
      points.add(Money.paise(closePaise));
      prevClose = closePaise;
    }
    candles.add(OhlcCandle(open: anchor, high: anchor, low: anchor, close: anchor));
    points.add(anchor);
    return SymbolPriceHistory._(points, candles);
  }

  List<Money> get points => List.unmodifiable(_points);
  List<OhlcCandle> get candles => List.unmodifiable(_candles);

  void record(Money price) {
    if (_points.length >= maxPoints) _points.removeFirst();
    _points.addLast(price);

    if (_ticksInCurrentCandle >= _ticksPerCandle) {
      _ticksInCurrentCandle = 1;
      if (_candles.length >= maxCandles) _candles.removeFirst();
      final open = _candles.isEmpty ? price : _candles.last.close;
      _candles.addLast(OhlcCandle(
        open: open,
        high: price > open ? price : open,
        low: price < open ? price : open,
        close: price,
      ));
      return;
    }

    _ticksInCurrentCandle++;
    final current = _candles.removeLast();
    _candles.addLast(OhlcCandle(
      open: current.open,
      high: price > current.high ? price : current.high,
      low: price < current.low ? price : current.low,
      close: price,
    ));
  }
}
