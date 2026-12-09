import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

enum OrderSide {
  buy('Buy'),
  sell('Sell');

  const OrderSide(this.label);
  final String label;
}


@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.placedAt,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  
  final Money price;
  final DateTime placedAt;

  
  final Money? realizedPnl;

  Money get value => price.times(quantity);

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'price': price.toJson(),
        'placedAt': placedAt.toIso8601String(),
        if (realizedPnl != null) 'realizedPnl': realizedPnl!.toJson(),
      };

  factory Order.fromJson(Map<String, Object?> json) {
    final pnl = json['realizedPnl'];
    return Order(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.values.byName(json['side'] as String),
      quantity: json['quantity'] as int,
      price: Money.fromJson(json['price']),
      placedAt: DateTime.parse(json['placedAt'] as String),
      realizedPnl: pnl == null ? null : Money.fromJson(pnl),
    );
  }
}
