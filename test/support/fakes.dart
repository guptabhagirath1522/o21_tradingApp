import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';
import 'package:trading_app/features/market/data/quote_store.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';

/// A feed whose prices are set explicitly by the test.
class ManualMarketFeed extends MarketFeed {
  final StreamController<PriceTick> _controller = StreamController.broadcast(sync: true);
  double _rate = 1;
  bool _running = false;

  void push(String symbol, Money price) =>
      _controller.add(PriceTick(symbol: symbol, price: price, timestamp: DateTime(2026)));

  @override
  List<String> get symbols => StockUniverse.symbols;

  @override
  Money previousClose(String symbol) => StockUniverse.bySymbol(symbol).referencePrice;

  @override
  Stream<PriceTick> get ticks => _controller.stream;

  @override
  bool get isRunning => _running;

  @override
  double get ticksPerSecondPerStock => _rate;

  @override
  set ticksPerSecondPerStock(double value) {
    _rate = value;
    notifyListeners();
  }

  @override
  void start() {
    _running = true;
    notifyListeners();
  }

  @override
  void stop() {
    _running = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}

/// A [QuoteStore] driven by [ManualMarketFeed] whose frame flushes are
/// controlled by the test.
class FakeMarket {
  FakeMarket({bool flushImmediately = true}) : _flushImmediately = flushImmediately {
    store = QuoteStore(feed: feed, scheduleFlush: _schedule);
  }

  final bool _flushImmediately;
  final ManualMarketFeed feed = ManualMarketFeed();
  late final QuoteStore store;
  final List<VoidCallback> _pending = [];
  bool _holdFlush = false;

  void _schedule(VoidCallback flush) {
    if (_flushImmediately && !_holdFlush) {
      flush();
    } else {
      _pending.add(flush);
    }
  }

  /// Publishes [price] for [symbol] as if a frame had rendered.
  void setPrice(String symbol, String price) {
    feed.push(symbol, Money.parse(price));
    flush();
  }

  /// Delivers a tick without publishing it, as if no frame has run yet.
  void emitUnflushed(String symbol, String price) {
    _holdFlush = true;
    feed.push(symbol, Money.parse(price));
    _holdFlush = false;
  }

  void flush() {
    final pending = List.of(_pending);
    _pending.clear();
    for (final f in pending) {
      f();
    }
  }

  void dispose() {
    store.dispose();
    feed.dispose();
  }
}

class FailingStore implements KeyValueStore {
  @override
  String? read(String key) => null;

  @override
  Future<void> write(String key, String value) async =>
      throw const StorageException('disk full');

  @override
  Future<void> delete(String key) async {}
}
