import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/config/app_config.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';
import 'package:trading_app/core/result.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order.dart';

import '../support/fakes.dart';

void main() {
  late FakeMarket market;
  late InMemoryStore storage;

  PortfolioController newController([KeyValueStore? store]) => PortfolioController(
        repository: PortfolioRepository(store ?? storage),
        quotes: market.store,
      );

  setUp(() {
    market = FakeMarket();
    storage = InMemoryStore();
  });

  tearDown(() => market.dispose());

  test('fresh install starts with the configured balance and nothing held', () {
    final portfolio = newController().portfolio;
    expect(portfolio.balance, AppConfig.startingBalance);
    expect(portfolio.holdings, isEmpty);
    expect(portfolio.orders, isEmpty);
  });

  test('buy debits qty × LTP at submit and creates a holding', () async {
    final controller = newController();
    market.setPrice('RELIANCE', '2945.55');

    final result = await controller.placeMarketOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 3);

    expect(result, isA<Ok<Order>>());
    final order = (result as Ok<Order>).value;
    expect(order.price, Money.parse('2945.55'));
    expect(order.value, Money.parse('8836.65'));
    final portfolio = controller.portfolio;
    expect(portfolio.balance, AppConfig.startingBalance - Money.parse('8836.65'));
    expect(portfolio.holdings['RELIANCE']!.quantity, 3);
    expect(portfolio.holdings['RELIANCE']!.averagePrice, Money.parse('2945.55'));
  });

  test('executes at the latest tick even if it has not been painted yet', () async {
    final controller = newController();
    market.setPrice('TCS', '4100.00');
    market.emitUnflushed('TCS', '4111.10');

    final result = await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
    expect((result as Ok<Order>).value.price, Money.parse('4111.10'));
  });

  test('second buy updates quantity and weighted average cost', () async {
    final controller = newController();
    market.setPrice('INFY', '100.00');
    await controller.placeMarketOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 1);
    market.setPrice('INFY', '100.00');
    await controller.placeMarketOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 1);
    market.setPrice('INFY', '100.01');
    await controller.placeMarketOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 1);

    final holding = controller.portfolio.holdings['INFY']!;
    expect(holding.quantity, 3);
    expect(holding.invested, Money.parse('300.01'));
    // 300.01 / 3 = 100.00333… displays as ₹100.00 but P&L uses the exact basis.
    expect(holding.averagePrice, Money.parse('100.00'));
    expect(holding.pnl(Money.parse('100.00')), Money.parse('-0.01'));
  });

  test('partial sell credits proceeds, keeps average cost, books P&L', () async {
    final controller = newController();
    market.setPrice('SBIN', '800.00');
    await controller.placeMarketOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 10);
    final balanceAfterBuy = controller.portfolio.balance;

    market.setPrice('SBIN', '850.50');
    final result = await controller.placeMarketOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 4);

    final order = (result as Ok<Order>).value;
    expect(order.realizedPnl, Money.parse('202.00'));
    final holding = controller.portfolio.holdings['SBIN']!;
    expect(holding.quantity, 6);
    expect(holding.averagePrice, Money.parse('800.00'));
    expect(controller.portfolio.balance, balanceAfterBuy + Money.parse('3402.00'));
  });

  test('selling the entire position removes the holding', () async {
    final controller = newController();
    market.setPrice('ITC', '478.60');
    await controller.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 5);
    await controller.placeMarketOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 5);

    expect(controller.portfolio.holdings, isEmpty);
    expect(controller.portfolio.balance, AppConfig.startingBalance);
    expect(controller.portfolio.orders.map((o) => o.side), [OrderSide.sell, OrderSide.buy]);
  });

  test('buy exceeding the balance is rejected without side effects', () async {
    final controller = newController();
    market.setPrice('LT', '3655.20');
    final result = await controller.placeMarketOrder(symbol: 'LT', side: OrderSide.buy, quantity: 1000);

    expect(result.errorOrNull, contains('Insufficient balance'));
    expect(controller.portfolio.balance, AppConfig.startingBalance);
    expect(controller.portfolio.orders, isEmpty);
  });

  test('selling more than held, or something not held, is rejected', () async {
    final controller = newController();
    final notHeld = await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 1);
    expect(notHeld.errorOrNull, contains("don't hold"));

    await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 2);
    final tooMany = await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 3);
    expect(tooMany.errorOrNull, contains('at most 2 shares'));
    expect(controller.portfolio.holdings['TCS']!.quantity, 2);
  });

  test('rejects zero, negative and oversized quantities', () async {
    final controller = newController();
    for (final qty in [0, -1, AppConfig.maxOrderQuantity + 1]) {
      final result = await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: qty);
      expect(result.isOk, isFalse, reason: '$qty');
    }
  });

  test('state survives a restart', () async {
    final controller = newController();
    market.setPrice('AXISBANK', '1184.70');
    await controller.placeMarketOrder(symbol: 'AXISBANK', side: OrderSide.buy, quantity: 7);

    final restored = newController().portfolio;
    expect(restored.balance, controller.portfolio.balance);
    expect(restored.holdings['AXISBANK']!.quantity, 7);
    expect(restored.holdings['AXISBANK']!.invested, Money.parse('8292.90'));
    expect(restored.orders.single.symbol, 'AXISBANK');
  });

  test('a failed save leaves wallet, holdings and history untouched', () async {
    final controller = newController(FailingStore());
    final result = await controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);

    expect(result.errorOrNull, contains('Could not save'));
    expect(controller.portfolio.balance, AppConfig.startingBalance);
    expect(controller.portfolio.holdings, isEmpty);
    expect(controller.portfolio.orders, isEmpty);
  });

  test('corrupt saved data falls back to a fresh account', () {
    final corrupt = InMemoryStore({PortfolioRepository.storageKey: '{"balance": "lots"}'});
    expect(newController(corrupt).portfolio.balance, AppConfig.startingBalance);

    final garbage = InMemoryStore({PortfolioRepository.storageKey: 'not json'});
    expect(newController(garbage).portfolio.balance, AppConfig.startingBalance);
  });
}
