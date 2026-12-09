import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/app_dependencies.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';

import 'fakes.dart';

class TestHarness {
  TestHarness(this.tester, this.market, this.deps, this.storage);

  final WidgetTester tester;
  final FakeMarket market;
  final AppDependencies deps;
  final InMemoryStore storage;

  /// Publishes a price and renders the resulting frame.
  Future<void> tick(String symbol, String price) async {
    market.setPrice(symbol, price);
    await tester.pump();
  }

  Future<void> openTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom-nav')),
        matching: find.byTooltip(label),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Runs [body] against the full app wired to a hand-driven market feed.
/// Pass the same [storage] to two tests' worth of builds to simulate restarts.
void testApp(
  String description,
  Future<void> Function(TestHarness h) body, {
  InMemoryStore Function()? storage,
}) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = storage?.call() ?? InMemoryStore();
    final market = FakeMarket();
    final deps = AppDependencies.forStorage(
      store,
      feed: market.feed,
      quotes: market.store,
    );
    await tester.pumpWidget(TradingApp(dependencies: deps));
    await tester.pump();
    try {
      await body(TestHarness(tester, market, deps, store));
    } finally {
      await tester.pumpWidget(const SizedBox());
      deps.dispose();
    }
  });
}
