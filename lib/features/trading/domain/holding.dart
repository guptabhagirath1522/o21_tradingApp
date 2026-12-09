import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../../core/money/percent.dart';






@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  }) : assert(quantity > 0);

  final String symbol;
  final int quantity;
  final Money invested;

  
  Money get averagePrice => invested.scaledBy(1, quantity);

  Money currentValue(Money ltp) => ltp.times(quantity);

  Money pnl(Money ltp) => currentValue(ltp) - invested;

  Percent pnlPercent(Money ltp) => Percent.ratio(pnl(ltp), invested);

  Holding add(int shares, Money cost) =>
      Holding(symbol: symbol, quantity: quantity + shares, invested: invested + cost);

  
  Money costOf(int shares) =>
      shares == quantity ? invested : invested.scaledBy(shares, quantity);

  Map<String, Object?> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'invested': invested.toJson(),
      };

  factory Holding.fromJson(Map<String, Object?> json) {
    final quantity = json['quantity'] as int;
    if (quantity <= 0) throw FormatException('Invalid holding quantity', quantity);
    return Holding(
      symbol: json['symbol'] as String,
      quantity: quantity,
      invested: Money.fromJson(json['invested']),
    );
  }
}
