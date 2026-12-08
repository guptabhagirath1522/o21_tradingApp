import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/result.dart';
import '../../market/data/quote_store.dart';
import '../data/portfolio_repository.dart';
import '../domain/holding.dart';
import '../domain/order.dart';
import '../domain/order_validation.dart';
import '../domain/portfolio.dart';

/// Owns the wallet, holdings and order history, and executes market orders.
class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required PortfolioRepository repository,
    required QuoteStore quotes,
    DateTime Function()? clock,
  })  : _repository = repository,
        _quotes = quotes,
        _clock = clock ?? DateTime.now,
        _portfolio = repository.load();

  final PortfolioRepository _repository;
  final QuoteStore _quotes;
  final DateTime Function() _clock;
  Portfolio _portfolio;
  bool _placing = false;
  int _orderCounter = 0;

  Portfolio get portfolio => _portfolio;

  /// Executes a market order at the LTP at the instant of the call.
  ///
  /// The new state is persisted before it becomes visible; if saving fails
  /// nothing changes and the caller gets an error, so the wallet, holdings
  /// and history can never disagree with each other.
  Future<Result<Order>> placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (_placing) return const Err('Another order is still being placed');
    if (quantity <= 0 || quantity > AppConfig.maxOrderQuantity) {
      return const Err('Invalid quantity');
    }

    final price = _quotes.latestQuote(symbol).ltp;
    final current = _portfolio;
    final error = validateOrder(
      side: side,
      symbol: symbol,
      quantity: quantity,
      price: price,
      balance: current.balance,
      heldQuantity: current.heldQuantity(symbol),
    );
    if (error != null) return Err(error);

    final now = _clock();
    final value = price.times(quantity);
    final holdings = {...current.holdings};
    final existing = holdings[symbol];
    final Order order;
    final Portfolio next;

    switch (side) {
      case OrderSide.buy:
        holdings[symbol] = existing?.add(quantity, value) ??
            Holding(symbol: symbol, quantity: quantity, invested: value);
        order = Order(id: _nextId(now), symbol: symbol, side: side, quantity: quantity, price: price, placedAt: now);
        next = Portfolio(balance: current.balance - value, holdings: holdings, orders: [order, ...current.orders]);
      case OrderSide.sell:
        final held = existing!;
        final cost = held.costOf(quantity);
        if (quantity == held.quantity) {
          holdings.remove(symbol);
        } else {
          holdings[symbol] = Holding(symbol: symbol, quantity: held.quantity - quantity, invested: held.invested - cost);
        }
        order = Order(
          id: _nextId(now),
          symbol: symbol,
          side: side,
          quantity: quantity,
          price: price,
          placedAt: now,
          realizedPnl: value - cost,
        );
        next = Portfolio(balance: current.balance + value, holdings: holdings, orders: [order, ...current.orders]);
    }

    _placing = true;
    try {
      await _repository.save(next);
    } on Object catch (error) {
      debugPrint('Order not saved: $error');
      return const Err('Could not save the order. Nothing was executed — please try again.');
    } finally {
      _placing = false;
    }
    _portfolio = next;
    notifyListeners();
    return Ok(order);
  }

  /// Restores a fresh account with the starting balance.
  Future<void> reset() async {
    await _repository.clear();
    _portfolio = Portfolio.initial(AppConfig.startingBalance);
    notifyListeners();
  }

  String _nextId(DateTime now) =>
      'ORD${now.millisecondsSinceEpoch}${(++_orderCounter % 1000).toString().padLeft(3, '0')}';
}
