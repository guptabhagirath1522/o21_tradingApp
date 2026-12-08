import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../../core/money/percent.dart';

/// A single trade print from the market-data feed.
@immutable
class PriceTick {
  const PriceTick({
    required this.symbol,
    required this.price,
    required this.timestamp,
  });

  final String symbol;
  final Money price;
  final DateTime timestamp;

  @override
  String toString() => 'PriceTick($symbol, $price)';
}

enum PriceDirection { up, down, unchanged }

/// The derived, displayable state of one instrument.
@immutable
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.dayHigh,
    required this.dayLow,
    required this.direction,
    required this.sequence,
    required this.updatedAt,
  });

  factory Quote.initial(String symbol, Money previousClose, DateTime now) => Quote(
        symbol: symbol,
        ltp: previousClose,
        previousClose: previousClose,
        dayHigh: previousClose,
        dayLow: previousClose,
        direction: PriceDirection.unchanged,
        sequence: 0,
        updatedAt: now,
      );

  final String symbol;

  /// Last traded price.
  final Money ltp;
  final Money previousClose;
  final Money dayHigh;
  final Money dayLow;

  /// Movement relative to the previously published quote; drives the flash.
  final PriceDirection direction;

  /// Monotonic per-symbol counter; changes whenever a new quote is published.
  final int sequence;
  final DateTime updatedAt;

  Money get change => ltp - previousClose;
  Percent get changePercent => Percent.ratio(change, previousClose);

  Quote copyWith({PriceDirection? direction, int? sequence}) => Quote(
        symbol: symbol,
        ltp: ltp,
        previousClose: previousClose,
        dayHigh: dayHigh,
        dayLow: dayLow,
        direction: direction ?? this.direction,
        sequence: sequence ?? this.sequence,
        updatedAt: updatedAt,
      );

  @override
  String toString() => 'Quote($symbol, ltp: $ltp, seq: $sequence)';
}
