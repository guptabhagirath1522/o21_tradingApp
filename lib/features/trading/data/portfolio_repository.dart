import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/persistence/key_value_store.dart';
import '../../market/domain/stock.dart';
import '../domain/portfolio.dart';

class PortfolioRepository {
  PortfolioRepository(this._store);

  static const String storageKey = 'portfolio.v1';

  final KeyValueStore _store;

  /// Loads the saved portfolio, or a fresh one with the starting balance.
  Portfolio load() {
    final json = readJsonObject(_store, storageKey);
    if (json == null) return Portfolio.initial(AppConfig.startingBalance);
    try {
      final portfolio = Portfolio.fromJson(json);
      final unknown = portfolio.holdings.keys.where((s) => !StockUniverse.contains(s));
      if (unknown.isNotEmpty) throw FormatException('Unknown symbols', unknown.join(','));
      return portfolio;
    } on Object catch (error) {
      // TypeError from a bad cast is as much "corrupt data" as FormatException.
      debugPrint('Discarding unreadable portfolio: $error');
      return Portfolio.initial(AppConfig.startingBalance);
    }
  }

  Future<void> save(Portfolio portfolio) =>
      _store.write(storageKey, jsonEncode(portfolio.toJson()));

  Future<void> clear() => _store.delete(storageKey);
}
