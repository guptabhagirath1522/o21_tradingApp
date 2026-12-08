import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';

void main() {
  group('Money', () {
    test('parses decimal strings exactly', () {
      expect(Money.parse('2945.5').paise, 294550);
      expect(Money.parse('0.05').paise, 5);
      expect(Money.parse('-12.3').paise, -1230);
      expect(Money.parse('7').paise, 700);
    });

    test('rejects malformed amounts', () {
      for (final bad in ['', 'abc', '1.234', '1,000', '--1', '.5']) {
        expect(() => Money.parse(bad), throwsFormatException, reason: bad);
      }
    });

    test('has no floating point drift', () {
      // 0.1 + 0.2 is the classic double failure case.
      expect(Money.parse('0.1') + Money.parse('0.2'), Money.parse('0.3'));

      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += Money.parse('0.10');
      }
      expect(total, const Money.rupees(100));

      expect(Money.parse('1712.45').times(3), Money.parse('5137.35'));
    });

    test('scaledBy rounds half away from zero', () {
      expect(const Money.paise(10).scaledBy(1, 4), const Money.paise(3)); // 2.5
      expect(const Money.paise(-10).scaledBy(1, 4), const Money.paise(-3));
      expect(const Money.paise(10).scaledBy(1, 3), const Money.paise(3)); // 3.33
      expect(const Money.paise(100).scaledBy(2, 3), const Money.paise(67));
    });

    test('scaledBy does not overflow on large intermediates', () {
      const big = Money.paise(9000000000000000); // ~₹90 trillion
      expect(big.scaledBy(1000, 1000), big);
    });

    test('formats with Indian grouping', () {
      expect(Money.parse('1234567.8').format(), '₹12,34,567.80');
      expect(Money.parse('999.99').format(), '₹999.99');
      expect(Money.parse('1000').format(), '₹1,000.00');
      expect(Money.parse('100000').format(), '₹1,00,000.00');
      expect(Money.parse('-45.5').format(), '-₹45.50');
      expect(Money.parse('45.5').format(signed: true), '+₹45.50');
      expect(Money.zero.format(signed: true), '₹0.00');
      expect(Money.parse('12.3').format(symbol: false), '12.30');
    });

    test('round-trips through json', () {
      const amount = Money.paise(123456);
      expect(Money.fromJson(amount.toJson()), amount);
      expect(() => Money.fromJson('12.5'), throwsFormatException);
    });
  });

  group('Percent', () {
    test('computes ratios to two decimals', () {
      expect(Percent.ratio(const Money.rupees(1), const Money.rupees(3)).format(), '+33.33%');
      expect(Percent.ratio(const Money.rupees(-2), const Money.rupees(3)).format(), '-66.67%');
      expect(Percent.ratio(const Money.rupees(5), Money.zero), Percent.zero);
      expect(Percent.zero.format(), '0.00%');
    });
  });
}
