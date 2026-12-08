import 'package:flutter/foundation.dart';

@immutable
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required List<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;

  /// Display order, as arranged by the user.
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: symbols ?? this.symbols,
      );

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<String, Object?> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        symbols: [for (final s in json['symbols'] as List<Object?>) s as String],
      );
}
