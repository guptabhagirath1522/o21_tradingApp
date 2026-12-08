import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/shared/widgets/price_flash.dart';

import '../support/rebuild_tracker.dart';
import '../support/test_app.dart';

Color flashColorFor(WidgetTester tester, String symbol) {
  final row = find.byKey(ValueKey(symbol));
  final flash = find.descendant(of: row, matching: find.byType(PriceFlash));
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: flash, matching: find.byType(DecoratedBox)).first,
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  testApp('shows all ten stocks with LTP, change and change %', (h) async {
    for (final stock in StockUniverse.all) {
      expect(find.text(stock.symbol), findsOneWidget);
    }
    await h.tick('RELIANCE', '2975.00'); // +29.50 vs 2945.50
    expect(find.text('2,975.00'), findsOneWidget);
    expect(find.text('+29.50'), findsOneWidget);
    expect(find.text('+1.00%'), findsOneWidget);
  });

  testApp('a tick rebuilds only the cells of the affected stock', (h) async {
    final rebuilt = await rebuiltQuoteCells(() => h.tick('SBIN', '850.00'));
    expect(rebuilt, ['SBIN']);
  });

  testApp('flash is green on an up-tick and red on a down-tick', (h) async {
    final colors = MarketColors.of(h.tester.element(find.text('TCS')));

    await h.tick('TCS', '4150.00');
    await h.tester.pump(const Duration(milliseconds: 50));
    final up = flashColorFor(h.tester, 'TCS');
    expect(up.withValues(alpha: 1), colors.up);
    expect(up.a, greaterThan(0));

    await h.tick('TCS', '4100.00');
    await h.tester.pump(const Duration(milliseconds: 50));
    expect(flashColorFor(h.tester, 'TCS').withValues(alpha: 1), colors.down);

    await h.tester.pump(PriceFlash.duration);
    expect(flashColorFor(h.tester, 'TCS').a, 0, reason: 'flash fades out');
  });

  testApp('prices are current after navigating away and back', (h) async {
    await h.openTab('Orders');
    await h.tick('INFY', '1900.00'); // arrives while the market tab is gone
    await h.openTab('Market');
    expect(find.text('1,900.00'), findsOneWidget);
  });

  testApp('a 100 ticks/frame burst renders without errors', (h) async {
    final symbols = StockUniverse.symbols;
    for (var frame = 0; frame < 30; frame++) {
      for (var i = 0; i < 100; i++) {
        final symbol = symbols[i % symbols.length];
        final base = StockUniverse.bySymbol(symbol).referencePrice.paise;
        h.market.feed.push(symbol, Money.paise(base + (frame + i) * 5));
      }
      await h.tester.pump(const Duration(milliseconds: 16));
    }
    expect(h.tester.takeException(), isNull);
  });
}
