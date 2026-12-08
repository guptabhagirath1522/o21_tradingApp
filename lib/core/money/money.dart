import 'package:flutter/foundation.dart';

/// An exact amount of Indian Rupees, stored as a whole number of paise.
///
/// All arithmetic is integer arithmetic, so values never accumulate binary
/// floating-point error (e.g. `0.1 + 0.2 != 0.3`).
@immutable
class Money implements Comparable<Money> {
  const Money.paise(this.paise);

  /// Builds an amount from whole rupees plus paise, e.g. `Money.rupees(2945, 50)`.
  const Money.rupees(int rupees, [int paise = 0]) : paise = rupees * 100 + paise;

  /// Parses a decimal rupee string such as `"2945.5"` or `"-12.05"` exactly.
  ///
  /// Throws [FormatException] for anything that is not a plain decimal with at
  /// most two fractional digits.
  factory Money.parse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) {
      throw FormatException('Not a valid rupee amount', input);
    }
    final negative = match.group(1) == '-';
    final rupees = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final paise = rupees * 100 + int.parse(fraction);
    return Money.paise(negative ? -paise : paise);
  }

  static final RegExp _pattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$');

  static const Money zero = Money.paise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  Money operator +(Money other) => Money.paise(paise + other.paise);
  Money operator -(Money other) => Money.paise(paise - other.paise);
  Money operator -() => Money.paise(-paise);
  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Exact product with a whole quantity, e.g. order value = qty × price.
  Money times(int quantity) => Money.paise(paise * quantity);

  /// `this × numerator ÷ denominator`, rounded half away from zero to the
  /// nearest paisa. The intermediate product uses [BigInt] so it cannot
  /// overflow.
  Money scaledBy(int numerator, int denominator) =>
      Money.paise(mulDivRound(paise, numerator, denominator));

  Money abs() => isNegative ? -this : this;

  /// Formats with Indian digit grouping, e.g. `₹12,34,567.80`.
  ///
  /// [signed] prefixes positive values with `+`; negative values always get
  /// a leading `-`.
  String format({bool symbol = true, bool signed = false}) {
    final sign = isNegative ? '-' : (signed && isPositive ? '+' : '');
    final absolute = paise.abs();
    final rupees = groupIndian(absolute ~/ 100);
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return '$sign${symbol ? '₹' : ''}$rupees.$fraction';
  }

  int toJson() => paise;

  static Money fromJson(Object? json) {
    if (json is int) return Money.paise(json);
    throw FormatException('Expected an integer number of paise', json);
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();
}

/// `a × b ÷ c` rounded half away from zero, computed without overflow.
int mulDivRound(int a, int b, int c) {
  if (c == 0) throw ArgumentError.value(c, 'c', 'Division by zero');
  final numerator = BigInt.from(a) * BigInt.from(b);
  final divisor = BigInt.from(c);
  final quotient = numerator ~/ divisor;
  final remainder = numerator.remainder(divisor);
  final roundsAway = remainder.abs() * BigInt.two >= divisor.abs();
  if (!roundsAway) return quotient.toInt();
  final negative = numerator.isNegative != divisor.isNegative;
  return (negative ? quotient - BigInt.one : quotient + BigInt.one).toInt();
}

/// Groups a non-negative integer the Indian way: `1234567` → `12,34,567`.
String groupIndian(int value) {
  assert(value >= 0);
  final digits = value.toString();
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  var head = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) groups.insert(0, head);
  return '${groups.join(',')},$lastThree';
}
