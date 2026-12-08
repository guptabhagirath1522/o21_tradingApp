import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';
import 'order.dart';

/// Result of parsing the quantity text field.
typedef QuantityInput = ({int? quantity, String? error});

final RegExp _number = RegExp(r'^[+-]?\d*\.?\d*$');

/// Parses raw quantity text, rejecting empty, non-numeric, fractional,
/// zero, negative and oversized input with a message suitable for inline UI.
QuantityInput parseQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return (quantity: null, error: 'Enter a quantity');
  if (!_number.hasMatch(text) || !text.contains(RegExp(r'\d'))) {
    return (quantity: null, error: 'Enter a valid number');
  }
  if (text.startsWith('-')) {
    return (quantity: null, error: 'Quantity must be greater than zero');
  }
  if (text.contains('.')) {
    return (quantity: null, error: 'Quantity must be a whole number of shares');
  }
  // Very long digit strings would overflow int.parse; they're over the cap anyway.
  final value = text.replaceFirst('+', '').length > 9 ? null : int.tryParse(text);
  if (value == null || value > AppConfig.maxOrderQuantity) {
    return (
      quantity: null,
      error: 'Maximum ${groupIndian(AppConfig.maxOrderQuantity)} shares per order',
    );
  }
  if (value == 0) return (quantity: null, error: 'Quantity must be greater than zero');
  return (quantity: value, error: null);
}

/// Checks an order against the wallet (buys) or position (sells).
/// Returns a user-facing reason when the order cannot be placed.
String? validateOrder({
  required OrderSide side,
  required String symbol,
  required int quantity,
  required Money price,
  required Money balance,
  required int heldQuantity,
}) {
  switch (side) {
    case OrderSide.buy:
      final value = price.times(quantity);
      if (value > balance) {
        return 'Insufficient balance: order value ${value.format()} exceeds '
            'available ${balance.format()}';
      }
    case OrderSide.sell:
      if (heldQuantity == 0) return 'You don\'t hold any $symbol to sell';
      if (quantity > heldQuantity) {
        return 'You can sell at most $heldQuantity '
            '${heldQuantity == 1 ? 'share' : 'shares'} of $symbol';
      }
  }
  return null;
}
