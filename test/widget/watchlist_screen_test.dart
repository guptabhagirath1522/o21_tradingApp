import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../support/rebuild_tracker.dart';
import '../support/test_app.dart';

Finder rowOf(String symbol) =>
    find.ancestor(of: find.text(symbol), matching: find.byType(Dismissible));

/// Symbols in on-screen order, top to bottom.
List<String> visibleOrder(WidgetTester tester) {
  final rows = tester
      .widgetList<Dismissible>(find.byType(Dismissible))
      .toList();
  final keyed = [
    for (final row in rows)
      (
        symbol: (row.key! as ValueKey<String>).value.split('/').last,
        y: tester.getTopLeft(find.byWidget(row)).dy,
      ),
  ]..sort((a, b) => a.y.compareTo(b.y));
  return [for (final r in keyed) r.symbol];
}

void main() {
  testApp('seeded watchlist shows live rows', (h) async {
    await h.openTab('Watchlists');
    expect(visibleOrder(h.tester), [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
    ]);

    await h.tick('INFY', '1880.00');
    expect(
      find.descendant(of: rowOf('INFY'), matching: find.text('1,880.00')),
      findsOneWidget,
    );
  });

  testApp('the same stock shows identical prices in two watchlists', (h) async {
    await h.openTab('Watchlists');
    await h.tick('HDFCBANK', '1720.15');
    expect(
      find.descendant(of: rowOf('HDFCBANK'), matching: find.text('1,720.15')),
      findsOneWidget,
    );

    await h.tester.tap(find.textContaining('Banks'));
    await h.tester.pumpAndSettle();
    expect(
      find.descendant(of: rowOf('HDFCBANK'), matching: find.text('1,720.15')),
      findsOneWidget,
    );
    expect(
      identical(
        h.deps.quotes.listenable('HDFCBANK'),
        h.deps.quotes.listenable('HDFCBANK'),
      ),
      isTrue,
    );
  });

  testApp('after a reorder each row still shows its own price', (h) async {
    await h.openTab('Watchlists');
    final id = h.deps.watchlists.selected!.id;
    await h.deps.watchlists.move(id, 0, 4); // RELIANCE to the bottom
    await h.tester.pumpAndSettle();
    expect(visibleOrder(h.tester), [
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
      'RELIANCE',
    ]);

    await h.tick('RELIANCE', '3000.00');
    await h.tick('TCS', '4000.00');
    expect(
      find.descendant(of: rowOf('RELIANCE'), matching: find.text('3,000.00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rowOf('TCS'), matching: find.text('4,000.00')),
      findsOneWidget,
    );
  });

  testApp('drag handle reorders rows', (h) async {
    await h.openTab('Watchlists');
    final handle = find.descendant(
      of: rowOf('RELIANCE'),
      matching: find.byIcon(Icons.drag_indicator),
    );
    final gesture = await h.tester.startGesture(h.tester.getCenter(handle));
    await h.tester.pump(kLongPressTimeout);
    await gesture.moveBy(
      const Offset(0, 140),
      timeStamp: const Duration(milliseconds: 100),
    );
    await h.tester.pump();
    await gesture.moveBy(
      const Offset(0, 10),
      timeStamp: const Duration(milliseconds: 200),
    );
    await h.tester.pump();
    await gesture.up();
    await h.tester.pumpAndSettle();
    expect(visibleOrder(h.tester).first, isNot('RELIANCE'));
    expect(h.deps.watchlists.selected!.symbols.first, isNot('RELIANCE'));
  });

  testApp('swipe removes a stock, which then stops receiving updates', (
    h,
  ) async {
    await h.openTab('Watchlists');
    await h.tester.drag(rowOf('TCS'), const Offset(-600, 0));
    await h.tester.pumpAndSettle();
    expect(rowOf('TCS'), findsNothing);
    expect(find.text('TCS removed from Watchlist 1'), findsOneWidget);

    final rebuilt = await rebuiltQuoteCells(() => h.tick('TCS', '4200.00'));
    expect(rebuilt, isEmpty);
  });

  testApp('removing every stock shows the empty state', (h) async {
    await h.openTab('Watchlists');
    final id = h.deps.watchlists.selected!.id;
    await h.deps.watchlists.setSymbols(id, {});
    await h.tester.pumpAndSettle();
    expect(find.text('Watchlist 1 is empty'), findsOneWidget);
  });

  testApp('deleting all watchlists shows a create prompt', (h) async {
    await h.openTab('Watchlists');
    for (final w in h.deps.watchlists.watchlists) {
      await h.deps.watchlists.delete(w.id);
    }
    await h.tester.pumpAndSettle();
    expect(find.text('No watchlists'), findsOneWidget);
    expect(find.text('Create watchlist'), findsOneWidget);
  });

  testApp('create a watchlist and add stocks with the picker', (h) async {
    await h.openTab('Watchlists');
    await h.tester.tap(find.byTooltip('Watchlist actions'));
    await h.tester.pumpAndSettle();
    await h.tester.tap(find.text('New watchlist'));
    await h.tester.pumpAndSettle();
    await h.tester.enterText(find.byType(TextField), 'Momentum');
    await h.tester.tap(find.text('Create'));
    await h.tester.pumpAndSettle();
    expect(find.text('Momentum is empty'), findsOneWidget);

    await h.tester.tap(find.text('Add stocks').last);
    await h.tester.pumpAndSettle();
    await h.tester.tap(find.widgetWithText(CheckboxListTile, 'ITC'));
    await h.tester.tap(find.widgetWithText(CheckboxListTile, 'LT'));
    await h.tester.pump();
    await h.tester.tap(find.text('Save (2 selected)'));
    await h.tester.pumpAndSettle();
    expect(visibleOrder(h.tester), ['ITC', 'LT']);
  });

  testApp('tapping a row opens a pre-filled order ticket', (h) async {
    await h.openTab('Watchlists');
    await h.tester.tap(find.text('ICICIBANK'));
    await h.tester.pumpAndSettle();
    expect(find.byType(OrderTicketScreen), findsOneWidget);
    expect(find.text('Buy ICICIBANK'), findsOneWidget);
  });

  InMemoryStore? shared;
  testApp('edits are made before a restart...', (h) async {
    final id = h.deps.watchlists.selected!.id;
    await h.deps.watchlists.removeSymbol(id, 'INFY');
    await h.deps.watchlists.move(id, 3, 0);
  }, storage: () => shared = InMemoryStore());
  testApp('...and restored after it', (h) async {
    await h.openTab('Watchlists');
    expect(visibleOrder(h.tester), [
      'ICICIBANK',
      'RELIANCE',
      'TCS',
      'HDFCBANK',
    ]);
    expect(rowOf('INFY'), findsNothing);
  }, storage: () => shared!);
}
