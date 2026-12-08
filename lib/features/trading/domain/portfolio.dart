import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import 'holding.dart';
import 'order.dart';

/// Wallet, positions and order history, persisted together as one snapshot so
/// a crash can never leave a debited wallet without its matching holding.
@immutable
class Portfolio {
  Portfolio({
    required this.balance,
    required Map<String, Holding> holdings,
    required List<Order> orders,
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  factory Portfolio.initial(Money balance) =>
      Portfolio(balance: balance, holdings: const {}, orders: const []);

  /// Available cash.
  final Money balance;
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  Map<String, Object?> toJson() => {
        'version': 1,
        'balance': balance.toJson(),
        'holdings': [for (final h in holdings.values) h.toJson()],
        'orders': [for (final o in orders) o.toJson()],
      };

  factory Portfolio.fromJson(Map<String, Object?> json) {
    final holdings = [
      for (final item in json['holdings'] as List<Object?>)
        Holding.fromJson(item as Map<String, Object?>),
    ];
    return Portfolio(
      balance: Money.fromJson(json['balance']),
      holdings: {for (final h in holdings) h.symbol: h},
      orders: [
        for (final item in json['orders'] as List<Object?>)
          Order.fromJson(item as Map<String, Object?>),
      ],
    );
  }
}
