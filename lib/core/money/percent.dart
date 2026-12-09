import 'package:flutter/foundation.dart';

import 'money.dart';

@immutable
class Percent implements Comparable<Percent> {
  const Percent.basisPoints(this.basisPoints);

  factory Percent.ratio(Money part, Money whole) {
    if (whole.isZero) return zero;
    return Percent.basisPoints(mulDivRound(part.paise, 10000, whole.paise));
  }

  static const Percent zero = Percent.basisPoints(0);

  final int basisPoints;

  bool get isNegative => basisPoints < 0;
  bool get isPositive => basisPoints > 0;

  String format({bool signed = true}) {
    final sign = basisPoints < 0 ? '-' : (signed && basisPoints > 0 ? '+' : '');
    final absolute = basisPoints.abs();
    final whole = absolute ~/ 100;
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return '$sign$whole.$fraction%';
  }

  @override
  int compareTo(Percent other) => basisPoints.compareTo(other.basisPoints);

  @override
  bool operator ==(Object other) =>
      other is Percent && other.basisPoints == basisPoints;

  @override
  int get hashCode => basisPoints.hashCode;

  @override
  String toString() => format();
}
