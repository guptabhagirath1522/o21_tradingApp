import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/money/money.dart';
import '../domain/market_feed.dart';
import '../domain/price_history.dart';
import '../domain/quote.dart';

typedef FlushScheduler = void Function(VoidCallback flush);

class QuoteStore {
  QuoteStore({
    required MarketFeed feed,
    FlushScheduler? scheduleFlush,
    DateTime Function()? clock,
  }) : _scheduleFlush = scheduleFlush ?? _nextFrame,
       _clock = clock ?? DateTime.now {
    final now = _clock();
    for (final symbol in feed.symbols) {
      final close = feed.previousClose(symbol);
      final initial = Quote.initial(symbol, close, now);
      _latest[symbol] = initial;
      _published[symbol] = ValueNotifier(initial);
      _history[symbol] = SymbolPriceHistory.seeded(close, symbol.hashCode);
    }
    _subscription = feed.ticks.listen(_onTick);
    _throughputTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      throughput.value = _ticksThisSecond;
      _ticksThisSecond = 0;
    });
  }

  final FlushScheduler _scheduleFlush;
  final DateTime Function() _clock;
  final Map<String, Quote> _latest = {};
  final Map<String, ValueNotifier<Quote>> _published = {};
  final Map<String, SymbolPriceHistory> _history = {};
  final Set<String> _dirty = {};
  late final StreamSubscription<PriceTick> _subscription;
  late final Timer _throughputTimer;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _ticksThisSecond = 0;

  final ValueNotifier<int> throughput = ValueNotifier(0);

  Iterable<String> get symbols => _published.keys;

  ValueListenable<Quote> listenable(String symbol) => _notifier(symbol);

  Quote quoteOf(String symbol) => _notifier(symbol).value;

  List<Money> priceHistory(String symbol) {
    _notifier(symbol);
    return _history[symbol]!.points;
  }

  List<OhlcCandle> candlesOf(String symbol) {
    _notifier(symbol);
    return _history[symbol]!.candles;
  }

  Quote latestQuote(String symbol) {
    _notifier(symbol); // validates the symbol
    return _latest[symbol]!;
  }

  Listenable listenableFor(Iterable<String> symbols) =>
      Listenable.merge([for (final s in symbols) _notifier(s)]);

  ValueNotifier<Quote> _notifier(String symbol) =>
      _published[symbol] ??
      (throw ArgumentError.value(symbol, 'symbol', 'Unknown stock'));

  void _onTick(PriceTick tick) {
    final previous = _latest[tick.symbol];
    if (previous == null || _disposed) return;
    _ticksThisSecond++;
    final price = tick.price;
    _latest[tick.symbol] = Quote(
      symbol: tick.symbol,
      ltp: price,
      previousClose: previous.previousClose,
      dayHigh: price > previous.dayHigh ? price : previous.dayHigh,
      dayLow: price < previous.dayLow ? price : previous.dayLow,
      direction: previous.direction,
      sequence: previous.sequence,
      updatedAt: tick.timestamp,
    );
    _dirty.add(tick.symbol);
    if (!_flushScheduled) {
      _flushScheduled = true;
      _scheduleFlush(_flush);
    }
  }

  void _flush() {
    _flushScheduled = false;
    if (_disposed) return;
    final symbols = _dirty.toList(growable: false);
    _dirty.clear();
    for (final symbol in symbols) {
      final notifier = _published[symbol]!;
      final shown = notifier.value;
      final next = _latest[symbol]!;
      if (next.ltp == shown.ltp &&
          next.dayHigh == shown.dayHigh &&
          next.dayLow == shown.dayLow) {
        continue; // Nothing visible changed; skip the rebuild.
      }
      final direction = switch (next.ltp.compareTo(shown.ltp)) {
        > 0 => PriceDirection.up,
        < 0 => PriceDirection.down,
        _ => PriceDirection.unchanged,
      };
      final published = next.copyWith(
        direction: direction,
        sequence: shown.sequence + 1,
      );
      _latest[symbol] = published;
      _history[symbol]!.record(published.ltp);
      notifier.value = published;
    }
  }

  static void _nextFrame(VoidCallback flush) {
    SchedulerBinding.instance.scheduleFrameCallback((_) => flush());
  }

  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _throughputTimer.cancel();
    for (final notifier in _published.values) {
      notifier.dispose();
    }
    throughput.dispose();
  }
}
