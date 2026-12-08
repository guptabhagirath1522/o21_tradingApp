import 'package:flutter/foundation.dart';

import 'money.dart';

/// A percentage held exactly in hundredths of a percent (basis points).
@immutable
class Percent implements Comparable<Percent> {
  const Percent.basisPoints(this.basisPoints);

  /// `part ÷ whole × 100`, rounded to two decimal places. A zero [whole]
  /// yields 0% rather than throwing, since "no cost basis" has no return.
  factory Percent.ratio(Money part, Money whole) {
    if (whole.isZero) return zero;
    return Percent.basisPoints(mulDivRound(part.paise, 10000, whole.paise));
  }

  static const Percent zero = Percent.basisPoints(0);

  final int basisPoints;

  bool get isNegative => basisPoints < 0;
  bool get isPositive => basisPoints > 0;

  /// e.g. `+1.25%`, `-0.40%`, `0.00%`.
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
