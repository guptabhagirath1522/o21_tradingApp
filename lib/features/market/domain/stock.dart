import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

@immutable
class Stock {
  const Stock({
    required this.symbol,
    required this.name,
    required this.referencePrice,
  });

  final String symbol;
  final String name;

  /// Previous close used to seed the mock feed and compute day change.
  final Money referencePrice;
}

/// The fixed universe of tradable instruments used throughout the app.
abstract final class StockUniverse {
  static const List<Stock> all = [
    Stock(symbol: 'RELIANCE', name: 'Reliance Industries', referencePrice: Money.paise(294550)),
    Stock(symbol: 'TCS', name: 'Tata Consultancy Services', referencePrice: Money.paise(412075)),
    Stock(symbol: 'INFY', name: 'Infosys', referencePrice: Money.paise(187530)),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', referencePrice: Money.paise(171245)),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank', referencePrice: Money.paise(126890)),
    Stock(symbol: 'SBIN', name: 'State Bank of India', referencePrice: Money.paise(84215)),
    Stock(symbol: 'ITC', name: 'ITC Limited', referencePrice: Money.paise(47860)),
    Stock(symbol: 'LT', name: 'Larsen & Toubro', referencePrice: Money.paise(365520)),
    Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel', referencePrice: Money.paise(159835)),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank', referencePrice: Money.paise(118470)),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static List<String> get symbols => [for (final s in all) s.symbol];

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);

  /// Throws [ArgumentError] for symbols outside the universe.
  static Stock bySymbol(String symbol) =>
      _bySymbol[symbol] ?? (throw ArgumentError.value(symbol, 'symbol', 'Unknown stock'));
}
