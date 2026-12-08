import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/data/quote_store.dart';
import 'package:trading_app/features/market/domain/quote.dart';

void main() {
  late MockMarketFeed feed;
  late QuoteStore store;
  late List<VoidCallback> pendingFlushes;

  void runFrame() {
    final flushes = List.of(pendingFlushes);
    pendingFlushes.clear();
    for (final flush in flushes) {
      flush();
    }
  }

  setUp(() {
    pendingFlushes = [];
    feed = MockMarketFeed(random: Random(7));
    store = QuoteStore(feed: feed, scheduleFlush: pendingFlushes.add);
  });

  tearDown(() {
    store.dispose();
    feed.dispose();
  });

  test('starts every symbol at its previous close', () {
    final quote = store.quoteOf('TCS');
    expect(quote.ltp, Money.parse('4120.75'));
    expect(quote.change, Money.zero);
    expect(quote.sequence, 0);
  });

  test('a tick only notifies listeners of that symbol', () {
    final notified = <String>[];
    for (final symbol in store.symbols) {
      store.listenable(symbol).addListener(() => notified.add(symbol));
    }

    // Force a visible change regardless of the random walk.
    var tick = feed.emitTick('SBIN');
    while (tick.price == store.quoteOf('SBIN').ltp) {
      tick = feed.emitTick('SBIN');
    }
    runFrame();

    expect(notified, ['SBIN']);
    expect(store.quoteOf('SBIN').ltp, tick.price);
  });

  test('bursts are coalesced into one publish per symbol per frame', () {
    var notifications = 0;
    store.listenable('INFY').addListener(() => notifications++);

    late PriceTick last;
    for (var i = 0; i < 50; i++) {
      last = feed.emitTick('INFY');
    }
    expect(pendingFlushes, hasLength(1), reason: 'only one flush is scheduled');
    expect(store.latestQuote('INFY').ltp, last.price, reason: 'latest is eager');

    runFrame();
    expect(notifications, lessThanOrEqualTo(1));
    expect(store.quoteOf('INFY').ltp, last.price);
  });

  test('direction compares against the previously shown price', () {
    final start = store.quoteOf('ITC').ltp;
    PriceTick tick;
    do {
      tick = feed.emitTick('ITC');
    } while (tick.price == start);
    runFrame();

    final quote = store.quoteOf('ITC');
    expect(quote.direction, tick.price > start ? PriceDirection.up : PriceDirection.down);
    expect(quote.sequence, 1);
    expect(quote.dayHigh >= quote.ltp && quote.dayLow <= quote.ltp, isTrue);
  });

  test('the same notifier backs every subscriber of a symbol', () {
    expect(identical(store.listenable('LT'), store.listenable('LT')), isTrue);
  });

  test('unknown symbols are rejected', () {
    expect(() => store.quoteOf('NOPE'), throwsArgumentError);
  });
}
