import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/theme.dart';
import 'package:trading_app/features/holdings/presentation/analytics_screen.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/shared/widgets/charts.dart';

import '../support/test_app.dart';

void main() {
  testApp('starts in Light Mint theme and toggles to Dark Mode', (h) async {
    final initial = AppPalette.of(h.tester.element(find.text('Market')));
    expect(initial.isDark, isFalse);

    await h.tester.tap(find.byTooltip('Switch to Dark Mode'));
    await h.tester.pumpAndSettle();

    final dark = AppPalette.of(h.tester.element(find.text('Market')));
    expect(dark.isDark, isTrue);
  });

  testApp('market search filters stocks live by symbol or name', (h) async {
    await h.tester.enterText(find.byType(TextField), 'Reliance');
    await h.tester.pumpAndSettle();

    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsNothing);
  });

  testApp('order ticket displays live line and candlestick charts', (h) async {
    await h.tester.tap(find.text('RELIANCE'));
    await h.tester.pumpAndSettle();

    expect(find.byType(PriceAreaChart), findsOneWidget);
    expect(find.text('Prev Close'), findsOneWidget);

    await h.tester.tap(find.text('Candles'));
    await h.tester.pumpAndSettle();
    expect(find.byType(CandlestickChart), findsOneWidget);
  });

  testApp('holdings analytics shows Portfolio, Performance, Win/Loss and Daily P&L for purchased stocks', (h) async {
    await h.tick('RELIANCE', '2950.00');
    await h.deps.portfolio.placeMarketOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 2);
    await h.tick('TCS', '4100.00');
    await h.deps.portfolio.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
    await h.tick('RELIANCE', '3000.00');
    await h.tick('TCS', '4050.00');

    await h.openTab('Holdings');
    await h.tester.tap(find.text('Portfolio Analytics'));
    await h.tester.pumpAndSettle();

    expect(find.byType(AnalyticsScreen), findsOneWidget);
    expect(find.text('Portfolio Allocation'), findsOneWidget);
    expect(find.byType(AllocationDonutChart), findsOneWidget);

    await h.tester.tap(find.text('Performance'));
    await h.tester.pumpAndSettle();
    expect(find.text('Portfolio Performance'), findsOneWidget);
    expect(find.byType(PriceAreaChart), findsOneWidget);

    await h.tester.tap(find.text('Win/Loss'));
    await h.tester.pumpAndSettle();
    expect(find.text('Win / Loss Breakdown'), findsOneWidget);

    await h.tester.tap(find.text('Daily P&L'));
    await h.tester.pumpAndSettle();
    expect(find.text('Gains & Losses by Stock'), findsOneWidget);
    expect(find.byType(DivergingBarChart), findsOneWidget);
    expect(find.text('Best Performer'), findsOneWidget);
    expect(find.text('Worst Performer'), findsOneWidget);
  });
}
