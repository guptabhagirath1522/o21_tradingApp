import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_validation.dart';

void main() {
  group('parseQuantity', () {
    test('accepts positive whole numbers', () {
      expect(parseQuantity('10').quantity, 10);
      expect(parseQuantity(' 7 ').quantity, 7);
      expect(parseQuantity('100000').quantity, 100000);
    });

    test('rejects fractional, negative, zero, empty and junk input', () {
      final cases = {
        '': 'Enter a quantity',
        '   ': 'Enter a quantity',
        '1.5': 'whole number',
        '2.0': 'whole number',
        '.5': 'whole number',
        '-3': 'greater than zero',
        '-0.5': 'greater than zero',
        '0': 'greater than zero',
        '000': 'greater than zero',
        'abc': 'valid number',
        '1e3': 'valid number',
        '-': 'valid number',
        '.': 'valid number',
        '100001': 'Maximum',
        '99999999999999999999': 'Maximum',
      };
      cases.forEach((input, message) {
        final result = parseQuantity(input);
        expect(result.quantity, isNull, reason: input);
        expect(result.error, contains(message), reason: input);
      });
    });
  });

  group('validateOrder', () {
    String? check({
      OrderSide side = OrderSide.buy,
      int quantity = 1,
      String price = '100.00',
      String balance = '1000.00',
      int held = 0,
    }) =>
        validateOrder(
          side: side,
          symbol: 'TCS',
          quantity: quantity,
          price: Money.parse(price),
          balance: Money.parse(balance),
          heldQuantity: held,
        );

    test('buy is allowed up to exactly the balance', () {
      expect(check(quantity: 10), isNull);
      expect(check(quantity: 11), contains('Insufficient balance'));
      expect(check(quantity: 3, price: '333.34', balance: '1000.00'), contains('Insufficient'));
      expect(check(quantity: 3, price: '333.33', balance: '1000.00'), isNull);
    });

    test('sell is limited to the held quantity', () {
      expect(check(side: OrderSide.sell, held: 0), contains("don't hold"));
      expect(check(side: OrderSide.sell, quantity: 5, held: 5), isNull);
      expect(check(side: OrderSide.sell, quantity: 6, held: 5), contains('at most 5'));
    });
  });
}
