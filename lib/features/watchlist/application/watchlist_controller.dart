import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/result.dart';
import '../../market/domain/stock.dart';
import '../data/watchlist_repository.dart';
import '../domain/watchlist.dart';

/// Manages the user's watchlists.
///
/// Mutations apply to memory synchronously (drag-to-reorder and swipe-to-
/// remove need the list to change in the same frame), then persist. Saves are
/// serialized and always write the latest snapshot, so a slow write can never
/// overwrite a newer one.
class WatchlistController extends ChangeNotifier {
  WatchlistController({required WatchlistRepository repository, DateTime Function()? clock})
      : _repository = repository,
        _clock = clock ?? DateTime.now {
    final snapshot = repository.load();
    _watchlists = snapshot.watchlists;
    _selectedId = _validSelection(snapshot.selectedId);
  }

  final WatchlistRepository _repository;
  final DateTime Function() _clock;
  late List<Watchlist> _watchlists;
  String? _selectedId;
  Future<void> _lastSave = Future.value();

  List<Watchlist> get watchlists => List.unmodifiable(_watchlists);

  Watchlist? get selected => _find(_selectedId);

  Watchlist? byId(String id) => _find(id);

  Future<Result<void>> select(String id) {
    if (_find(id) == null || id == _selectedId) return Future.value(const Ok(null));
    _selectedId = id;
    return _commit();
  }

  /// Returns a reason the name is unacceptable, or null if it is fine.
  String? validateName(String name, {String? excludingId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Name can\'t be empty';
    if (trimmed.length > AppConfig.maxWatchlistNameLength) {
      return 'Keep it under ${AppConfig.maxWatchlistNameLength} characters';
    }
    final clash = _watchlists.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == trimmed.toLowerCase(),
    );
    return clash ? 'A watchlist with this name already exists' : null;
  }

  bool get canCreate => _watchlists.length < AppConfig.maxWatchlists;

  Future<Result<Watchlist>> create(String name) async {
    if (!canCreate) return const Err('You can have up to ${AppConfig.maxWatchlists} watchlists');
    final error = validateName(name);
    if (error != null) return Err(error);
    final list = Watchlist(id: 'wl-${_clock().microsecondsSinceEpoch}', name: name.trim(), symbols: const []);
    _watchlists = [..._watchlists, list];
    _selectedId = list.id;
    final saved = await _commit();
    return switch (saved) {
      Ok() => Ok(list),
      Err(:final message) => Err(message),
    };
  }

  Future<Result<void>> rename(String id, String name) {
    final error = validateName(name, excludingId: id);
    if (error != null) return Future.value(Err(error));
    return _update(id, (w) => w.copyWith(name: name.trim()));
  }

  Future<Result<void>> delete(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return Future.value(const Err('Watchlist not found'));
    _watchlists = [..._watchlists]..removeAt(index);
    if (_selectedId == id) {
      _selectedId = _watchlists.isEmpty ? null : _watchlists[index.clamp(0, _watchlists.length - 1)].id;
    }
    return _commit();
  }

  /// Replaces the contents with [symbols], keeping the existing order of
  /// stocks that remain and appending new ones in universe order.
  Future<Result<void>> setSymbols(String id, Set<String> symbols) => _update(id, (w) {
        final kept = [for (final s in w.symbols) if (symbols.contains(s)) s];
        final added = [
          for (final s in StockUniverse.symbols)
            if (symbols.contains(s) && !kept.contains(s)) s,
        ];
        return w.copyWith(symbols: [...kept, ...added]);
      });

  Future<Result<void>> removeSymbol(String id, String symbol) =>
      _update(id, (w) => w.copyWith(symbols: [...w.symbols]..remove(symbol)));

  /// Puts [symbol] back at [index]; used to undo a removal.
  Future<Result<void>> insertSymbol(String id, String symbol, int index) => _update(id, (w) {
        if (w.symbols.contains(symbol) || !StockUniverse.contains(symbol)) return w;
        final symbols = [...w.symbols]..insert(index.clamp(0, w.symbols.length), symbol);
        return w.copyWith(symbols: symbols);
      });

  /// Moves the stock at [from] so that it ends up at index [to].
  Future<Result<void>> move(String id, int from, int to) => _update(id, (w) {
        if (from < 0 || from >= w.symbols.length || from == to) return w;
        final symbols = [...w.symbols];
        final symbol = symbols.removeAt(from);
        symbols.insert(to.clamp(0, symbols.length), symbol);
        return w.copyWith(symbols: symbols);
      });

  Future<Result<void>> reset() {
    final defaults = WatchlistRepository.defaults;
    _watchlists = defaults.watchlists;
    _selectedId = defaults.selectedId;
    return _commit();
  }

  Future<Result<void>> _update(String id, Watchlist Function(Watchlist) change) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return Future.value(const Err('Watchlist not found'));
    final updated = change(_watchlists[index]);
    if (identical(updated, _watchlists[index])) return Future.value(const Ok(null));
    _watchlists = [..._watchlists]..[index] = updated;
    return _commit();
  }

  Future<Result<void>> _commit() {
    notifyListeners();
    final completer = Completer<Result<void>>();
    _lastSave = _lastSave.then((_) async {
      try {
        await _repository.save((watchlists: _watchlists, selectedId: _selectedId));
        completer.complete(const Ok(null));
      } on Object catch (error) {
        debugPrint('Saving watchlists failed: $error');
        completer.complete(const Err('Couldn\'t save your watchlists. Recent changes may be lost on restart.'));
      }
    });
    return completer.future;
  }

  Watchlist? _find(String? id) {
    if (id == null) return null;
    for (final w in _watchlists) {
      if (w.id == id) return w;
    }
    return null;
  }

  String? _validSelection(String? id) =>
      _find(id)?.id ?? (_watchlists.isEmpty ? null : _watchlists.first.id);
}
