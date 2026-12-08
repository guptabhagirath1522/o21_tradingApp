import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../domain/market_feed.dart';
import '../domain/quote.dart';

/// Schedules [flush] to run once before the next frame is built.
typedef FlushScheduler = void Function(VoidCallback flush);

/// The single source of truth for prices in the app.
///
/// Every symbol owns one [ValueListenable]. Widgets subscribe to exactly the
/// symbols they render, so a tick for SBIN rebuilds SBIN cells only, and two
/// watchlists containing SBIN read the very same notifier.
///
/// Incoming ticks are applied to an internal "latest" map immediately but are
/// *published* to listeners at most once per frame. Under a burst of 100+
/// ticks/sec this coalesces work into one rebuild per affected symbol per
/// frame, so UI cost is bounded by the frame rate rather than the tick rate.
class QuoteStore {
  QuoteStore({
    required MarketFeed feed,
    FlushScheduler? scheduleFlush,
    DateTime Function()? clock,
  })  : _scheduleFlush = scheduleFlush ?? _nextFrame,
        _clock = clock ?? DateTime.now {
    final now = _clock();
    for (final symbol in feed.symbols) {
      final initial = Quote.initial(symbol, feed.previousClose(symbol), now);
      _latest[symbol] = initial;
      _published[symbol] = ValueNotifier(initial);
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
  final Set<String> _dirty = {};
  late final StreamSubscription<PriceTick> _subscription;
  late final Timer _throughputTimer;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _ticksThisSecond = 0;

  /// Ticks received during the last full second, for the feed status UI.
  final ValueNotifier<int> throughput = ValueNotifier(0);

  Iterable<String> get symbols => _published.keys;

  /// Listenable for a symbol's published quote. Rebuild-scoped UI binds here.
  ValueListenable<Quote> listenable(String symbol) => _notifier(symbol);

  /// The quote currently shown on screen.
  Quote quoteOf(String symbol) => _notifier(symbol).value;

  /// The freshest quote including ticks not yet painted. Use this for order
  /// execution so fills reflect the LTP at the instant of submission.
  Quote latestQuote(String symbol) {
    _notifier(symbol); // validates the symbol
    return _latest[symbol]!;
  }

  /// Notifies when any of [symbols] publishes a new quote.
  Listenable listenableFor(Iterable<String> symbols) =>
      Listenable.merge([for (final s in symbols) _notifier(s)]);

  ValueNotifier<Quote> _notifier(String symbol) =>
      _published[symbol] ?? (throw ArgumentError.value(symbol, 'symbol', 'Unknown stock'));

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
      if (next.ltp == shown.ltp && next.dayHigh == shown.dayHigh && next.dayLow == shown.dayLow) {
        continue; // Nothing visible changed; skip the rebuild.
      }
      final direction = switch (next.ltp.compareTo(shown.ltp)) {
        > 0 => PriceDirection.up,
        < 0 => PriceDirection.down,
        _ => PriceDirection.unchanged,
      };
      final published = next.copyWith(direction: direction, sequence: shown.sequence + 1);
      _latest[symbol] = published;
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
