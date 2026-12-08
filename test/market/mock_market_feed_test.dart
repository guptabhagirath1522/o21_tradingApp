import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/config/app_config.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';

void main() {
  test('publishes all 10 required stocks', () {
    final feed = MockMarketFeed();
    addTearDown(feed.dispose);
    expect(feed.symbols, [
      'RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK',
      'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK',
    ]);
  });

  test('prices stay on the 5 paise grid and inside the ±8% band', () {
    final feed = MockMarketFeed(random: Random(42));
    addTearDown(feed.dispose);
    for (var i = 0; i < 20000; i++) {
      final tick = feed.emitTick();
      final reference = StockUniverse.bySymbol(tick.symbol).referencePrice.paise;
      expect(tick.price.paise % AppConfig.priceTickSizePaise, 0);
      expect(tick.price.paise, inInclusiveRange(reference * 0.92, reference * 1.08));
    }
  });

  test('emits at the configured rate, including stress rates', () {
    for (final rate in [1.0, 5.0, 20.0]) {
      fakeAsync((async) {
        final feed = MockMarketFeed(ticksPerSecondPerStock: rate, random: Random(1));
        final ticks = <PriceTick>[];
        feed.ticks.listen(ticks.add);
        feed.start();
        async.elapse(const Duration(seconds: 10));
        feed.dispose();

        final expected = rate * 10 * 10; // rate × 10 stocks × 10 seconds
        expect(ticks.length, closeTo(expected, expected * 0.02), reason: 'rate $rate');
        // Every stock should receive a share of the flow.
        expect(ticks.map((t) => t.symbol).toSet().length, 10);
      });
    }
  });

  test('rate changes take effect while running and stop halts emission', () {
    fakeAsync((async) {
      final feed = MockMarketFeed(ticksPerSecondPerStock: 1, random: Random(3));
      var count = 0;
      feed.ticks.listen((_) => count++);
      feed.start();
      async.elapse(const Duration(seconds: 1));
      expect(count, closeTo(10, 1));

      count = 0;
      feed.ticksPerSecondPerStock = 10;
      async.elapse(const Duration(seconds: 1));
      expect(count, closeTo(100, 2));

      feed.stop();
      count = 0;
      async.elapse(const Duration(seconds: 5));
      expect(count, 0);
      feed.dispose();
    });
  });

  test('rejects invalid rates', () {
    final feed = MockMarketFeed();
    addTearDown(feed.dispose);
    expect(() => feed.ticksPerSecondPerStock = 0, throwsArgumentError);
    expect(() => feed.ticksPerSecondPerStock = -1, throwsArgumentError);
    expect(() => feed.ticksPerSecondPerStock = double.nan, throwsArgumentError);
  });
}
