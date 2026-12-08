import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/persistence/key_value_store.dart';
import '../../market/domain/stock.dart';
import '../domain/watchlist.dart';

typedef WatchlistSnapshot = ({List<Watchlist> watchlists, String? selectedId});

class WatchlistRepository {
  WatchlistRepository(this._store);

  static const String storageKey = 'watchlists.v1';

  final KeyValueStore _store;

  /// First-launch content: two lists sharing HDFCBANK and ICICIBANK.
  static WatchlistSnapshot get defaults => (
        watchlists: [
          Watchlist(id: 'default-1', name: 'Watchlist 1', symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK']),
          Watchlist(id: 'default-2', name: 'Banks', symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK']),
        ],
        selectedId: 'default-1',
      );

  WatchlistSnapshot load() {
    final json = readJsonObject(_store, storageKey);
    if (json == null) return defaults;
    try {
      final lists = [
        for (final item in json['watchlists'] as List<Object?>)
          _sanitize(Watchlist.fromJson(item as Map<String, Object?>)),
      ];
      return (watchlists: lists, selectedId: json['selectedId'] as String?);
    } on Object catch (error) {
      debugPrint('Discarding unreadable watchlists: $error');
      return defaults;
    }
  }

  Future<void> save(WatchlistSnapshot snapshot) => _store.write(
        storageKey,
        jsonEncode({
          'version': 1,
          'selectedId': snapshot.selectedId,
          'watchlists': [for (final w in snapshot.watchlists) w.toJson()],
        }),
      );

  /// Drops unknown and duplicate symbols that could only come from a bad save.
  Watchlist _sanitize(Watchlist list) {
    final seen = <String>{};
    final symbols = [
      for (final s in list.symbols)
        if (StockUniverse.contains(s) && seen.add(s)) s,
    ];
    return symbols.length == list.symbols.length ? list : list.copyWith(symbols: symbols);
  }
}
