import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/config/app_config.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';
import 'package:trading_app/features/holdings/presentation/holding_row.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_screen.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../support/rebuild_tracker.dart';
import '../support/test_app.dart';

Finder get submitButton => find.byType(FilledButton).last;

bool isEnabled(WidgetTester tester, Finder button) => tester.widget<FilledButton>(button).onPressed != null;

Future<void> openTicket(TestHarness h, String symbol) async {
  await h.tester.tap(find.text(symbol).first);
  await h.tester.pumpAndSettle();
  expect(find.byType(OrderTicketScreen), findsOneWidget);
}

Future<void> enterQuantity(TestHarness h, String text) async {
  await h.tester.enterText(find.byKey(const Key('quantity-field')), text);
  await h.tester.pump();
}

Future<void> buy(TestHarness h, String symbol, String price, int quantity) async {
  await h.tick(symbol, price);
  final result = await h.deps.portfolio.placeMarketOrder(symbol: symbol, side: OrderSide.buy, quantity: quantity);
  expect(result.isOk, isTrue, reason: result.errorOrNull);
  await h.tester.pump();
}

/// Holding rows in on-screen order.
List<String> holdingsOrder(WidgetTester tester) {
  final rows = tester.widgetList<HoldingRow>(find.byType(HoldingRow)).toList()
    ..sort((a, b) => tester.getTopLeft(find.byWidget(a)).dy.compareTo(tester.getTopLeft(find.byWidget(b)).dy));
  return [for (final r in rows) r.holding.symbol];
}

void main() {
  group('Buy/Sell ticket', () {
    testApp('LTP and order value update live while the ticket is open', (h) async {
      await h.tick('SBIN', '800.00');
      await openTicket(h, 'SBIN');
      await enterQuantity(h, '3');
      expect(find.text('₹2,400.00'), findsOneWidget);

      await h.tick('SBIN', '812.35');
      expect(find.text('₹812.35'), findsWidgets);
      expect(find.text('₹2,437.05'), findsOneWidget);
    });

    testApp('fractional, negative, zero and empty quantities block submit', (h) async {
      await openTicket(h, 'TCS');
      final cases = {
        '1.5': 'Quantity must be a whole number of shares',
        '-2': 'Quantity must be greater than zero',
        '0': 'Quantity must be greater than zero',
        '': 'Enter a quantity',
        'abc': 'Enter a valid number',
      };
      for (final MapEntry(key: input, value: message) in cases.entries) {
        await enterQuantity(h, input);
        expect(find.text(message), findsOneWidget, reason: input);
        expect(isEnabled(h.tester, submitButton), isFalse, reason: input);
      }
      await enterQuantity(h, '2');
      expect(isEnabled(h.tester, submitButton), isTrue);
    });

    testApp('order value above the balance is blocked with a clear error', (h) async {
      await h.tick('LT', '3655.20');
      await openTicket(h, 'LT');
      await enterQuantity(h, '300'); // ₹10,96,560 > ₹10,00,000
      expect(find.textContaining('Insufficient balance'), findsOneWidget);
      expect(isEnabled(h.tester, submitButton), isFalse);

      // A falling price can bring the same quantity back within balance.
      await h.tick('LT', '3300.00');
      expect(find.textContaining('Insufficient balance'), findsNothing);
      expect(isEnabled(h.tester, submitButton), isTrue);
    });

    testApp('selling more than held is blocked', (h) async {
      await buy(h, 'ITC', '478.60', 5);
      await openTicket(h, 'ITC');
      await h.tester.tap(find.text('Sell'));
      await h.tester.pump();
      await enterQuantity(h, '6');
      expect(find.text('You can sell at most 5 shares of ITC'), findsOneWidget);
      expect(isEnabled(h.tester, submitButton), isFalse);
    });

    testApp('cancelling confirmation dialog leaves wallet and holdings unchanged', (h) async {
      await h.tick('INFY', '1875.35');
      await openTicket(h, 'INFY');
      await enterQuantity(h, '4');
      await h.tester.tap(submitButton);
      await h.tester.pumpAndSettle();

      expect(find.text('Confirm Buy Order'), findsOneWidget);
      await h.tester.tap(find.text('Cancel'));
      await h.tester.pumpAndSettle();

      expect(find.byType(OrderTicketScreen), findsOneWidget);
      expect(h.deps.portfolio.portfolio.balance, AppConfig.startingBalance);
      expect(h.deps.portfolio.portfolio.holdings, isEmpty);
    });

    testApp('successful buy shows confirmation, debits wallet, creates holding', (h) async {
      await h.tick('INFY', '1875.35');
      await openTicket(h, 'INFY');
      await enterQuantity(h, '4');
      await h.tester.tap(submitButton);
      await h.tester.pumpAndSettle();

      expect(find.text('Confirm Buy Order'), findsOneWidget);
      await h.tester.tap(find.text('Confirm Buy'));
      await h.tester.pumpAndSettle();

      expect(find.byType(OrderConfirmationScreen), findsOneWidget);
      expect(find.text('Buy order executed'), findsOneWidget);
      final spent = Money.parse('7501.40');
      expect(h.deps.portfolio.portfolio.balance, AppConfig.startingBalance - spent);
      expect(find.text((AppConfig.startingBalance - spent).format()), findsOneWidget);

      await h.tester.tap(find.text('View holdings'));
      await h.tester.pumpAndSettle();
      expect(holdingsOrder(h.tester), ['INFY']);
      expect(find.text('Qty 4 · Avg ₹1,875.35'), findsOneWidget);
    });
  });

  group('Holdings', () {
    testApp('shows an empty state without holdings', (h) async {
      await h.openTab('Holdings');
      expect(find.text('No holdings yet'), findsOneWidget);
    });

    testApp('buy updates qty and average; full sell removes the row', (h) async {
      await buy(h, 'TCS', '4000.00', 1);
      await buy(h, 'TCS', '4100.00', 1);
      await h.openTab('Holdings');
      expect(find.text('Qty 2 · Avg ₹4,050.00'), findsOneWidget);

      await h.deps.portfolio.placeMarketOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 2);
      await h.tester.pumpAndSettle();
      expect(find.byType(HoldingRow), findsNothing);
      expect(find.text('No holdings yet'), findsOneWidget);
    });

    testApp('P&L sort reorders when a row crosses from loss to gain', (h) async {
      await buy(h, 'SBIN', '800.00', 10);
      await buy(h, 'ITC', '500.00', 10);
      await h.tick('SBIN', '790.00'); // -100
      await h.tick('ITC', '505.00'); // +50
      await h.openTab('Holdings');
      expect(holdingsOrder(h.tester), ['ITC', 'SBIN']);

      await h.tick('SBIN', '820.00'); // +200, now ahead of ITC
      await h.tester.pump();
      expect(holdingsOrder(h.tester), ['SBIN', 'ITC']);
    });

    testApp('can sort by symbol and by current value', (h) async {
      await buy(h, 'TCS', '4000.00', 1);
      await buy(h, 'AXISBANK', '1000.00', 10);
      await buy(h, 'ITC', '500.00', 1);
      await h.openTab('Holdings');

      Future<void> sortBy(String label) async {
        await h.tester.tap(find.byTooltip('Sort holdings'));
        await h.tester.pumpAndSettle();
        await h.tester.tap(
          find.byWidgetPredicate((w) => w is CheckedPopupMenuItem && (w.child! as Text).data == label),
        );
        await h.tester.pumpAndSettle();
      }

      await sortBy('Symbol');
      expect(holdingsOrder(h.tester), ['AXISBANK', 'ITC', 'TCS']);
      await sortBy('Current value');
      expect(holdingsOrder(h.tester), ['AXISBANK', 'TCS', 'ITC']);
    });

    testApp('summary always equals the sum of the rows', (h) async {
      await buy(h, 'RELIANCE', '2945.55', 3);
      await buy(h, 'HDFCBANK', '1712.45', 7);
      await buy(h, 'BHARTIARTL', '1598.35', 2);
      await h.openTab('Holdings');

      for (final (symbol, price) in [('RELIANCE', '2950.10'), ('HDFCBANK', '1700.05'), ('BHARTIARTL', '1601.00')]) {
        await h.tick(symbol, price);
        var rowSum = Money.zero;
        for (final holding in h.deps.portfolio.portfolio.holdings.values) {
          rowSum += holding.pnl(h.deps.quotes.quoteOf(holding.symbol).ltp);
        }
        expect(find.text(rowSum.format(signed: true)), findsOneWidget, reason: 'after $symbol tick');
      }
    });

    testApp('a tick only rebuilds that holding, not the whole list', (h) async {
      for (final symbol in ['TCS', 'INFY', 'SBIN', 'ITC']) {
        await buy(h, symbol, '100.00', 1);
      }
      await h.openTab('Holdings');
      await h.tick('INFY', '150.00'); // settle sort order first

      final rebuilt = await rebuiltQuoteCells(() => h.tick('INFY', '151.00'));
      expect(rebuilt, ['INFY']);
    });

    testApp('all ten stocks held: heavy ticking stays error-free', (h) async {
      for (final symbol in ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK', 'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK']) {
        await buy(h, symbol, '100.00', 1);
      }
      await h.openTab('Holdings');
      expect(find.byType(HoldingRow), findsNWidgets(10));
      for (var frame = 0; frame < 60; frame++) {
        for (final symbol in h.deps.quotes.symbols) {
          h.market.feed.push(symbol, Money.paise(10000 + ((frame * 37 + symbol.length * 11) % 200) * 5));
        }
        await h.tester.pump(const Duration(milliseconds: 16));
      }
      expect(h.tester.takeException(), isNull);
    });
  });

  InMemoryStore? shared;
  testApp(
    'wallet, holdings and orders persist across restarts (before)',
    (h) async => buy(h, 'AXISBANK', '1184.70', 7),
    storage: () => shared = InMemoryStore(),
  );
  testApp(
    'wallet, holdings and orders persist across restarts (after)',
    (h) async {
      expect(h.deps.portfolio.portfolio.balance, AppConfig.startingBalance - Money.parse('8292.90'));
      await h.openTab('Holdings');
      expect(holdingsOrder(h.tester), ['AXISBANK']);
      await h.openTab('Orders');
      expect(find.text('7 × ₹1,184.70'), findsOneWidget);
    },
    storage: () => shared!,
  );
}
