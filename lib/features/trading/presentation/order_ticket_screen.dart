import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';
import '../../../core/result.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/label_value_row.dart';
import '../../../shared/widgets/price_flash.dart';
import '../../../shared/widgets/quote_builder.dart';
import '../../market/domain/stock.dart';
import '../domain/order.dart';
import '../domain/order_validation.dart';
import 'order_confirmation_screen.dart';

Future<void> openOrderTicket(BuildContext context, String symbol, {OrderSide side = OrderSide.buy}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side)),
    );

/// Market order ticket for one stock. Price, order value and the balance /
/// holding checks all re-evaluate live on every tick for this symbol.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({super.key, required this.symbol, this.initialSide = OrderSide.buy});

  final String symbol;
  final OrderSide initialSide;

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

/// Everything derived from the current inputs, price and portfolio.
typedef _TicketView = ({
  int? quantity,
  String? quantityError,
  Money? orderValue,
  String? orderError,
});

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late OrderSide _side = widget.initialSide;
  final TextEditingController _quantity = TextEditingController(text: '1');
  late final Listenable _live = Listenable.merge([
    AppScope.of(context).quotes.listenable(widget.symbol),
    AppScope.of(context).portfolio,
    _quantity,
  ]);
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  _TicketView _evaluate() {
    final deps = AppScope.of(context);
    final parsed = parseQuantity(_quantity.text);
    final quantity = parsed.quantity;
    if (quantity == null) {
      return (quantity: null, quantityError: parsed.error, orderValue: null, orderError: null);
    }
    final price = deps.quotes.quoteOf(widget.symbol).ltp;
    final portfolio = deps.portfolio.portfolio;
    return (
      quantity: quantity,
      quantityError: null,
      orderValue: price.times(quantity),
      orderError: validateOrder(
        side: _side,
        symbol: widget.symbol,
        quantity: quantity,
        price: price,
        balance: portfolio.balance,
        heldQuantity: portfolio.heldQuantity(widget.symbol),
      ),
    );
  }

  void _step(int delta) {
    final current = parseQuantity(_quantity.text).quantity ?? 0;
    final next = (current + delta).clamp(1, AppConfig.maxOrderQuantity);
    _quantity.value = TextEditingValue(
      text: '$next',
      selection: TextSelection.collapsed(offset: '$next'.length),
    );
    _clearSubmitError();
  }

  void _clearSubmitError() {
    if (_submitError != null) setState(() => _submitError = null);
  }

  Future<void> _submit() async {
    final quantity = parseQuantity(_quantity.text).quantity;
    if (quantity == null || _submitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    final result = await AppScope.of(context).portfolio.placeMarketOrder(
          symbol: widget.symbol,
          side: _side,
          quantity: quantity,
        );
    if (!mounted) return;
    switch (result) {
      case Ok(value: final order):
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => OrderConfirmationScreen(order: order)),
        );
      case Err(:final message):
        setState(() {
          _submitting = false;
          _submitError = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final sideColor = _side == OrderSide.buy ? colors.up : colors.down;
    return Scaffold(
      appBar: AppBar(title: Text('${_side.label} ${widget.symbol}')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _InstrumentHeader(symbol: widget.symbol),
                  const SizedBox(height: 20),
                  SegmentedButton<OrderSide>(
                    segments: const [
                      ButtonSegment(value: OrderSide.buy, label: Text('Buy'), icon: Icon(Icons.add_shopping_cart)),
                      ButtonSegment(value: OrderSide.sell, label: Text('Sell'), icon: Icon(Icons.sell_outlined)),
                    ],
                    selected: {_side},
                    onSelectionChanged: (selection) => setState(() {
                      _side = selection.single;
                      _submitError = null;
                    }),
                  ),
                  const SizedBox(height: 20),
                  ListenableBuilder(
                    listenable: _quantity,
                    builder: (context, _) => _QuantityField(
                      controller: _quantity,
                      error: parseQuantity(_quantity.text).error,
                      onStep: _step,
                      onChanged: (_) => _clearSubmitError(),
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListenableBuilder(
                    listenable: _live,
                    builder: (context, _) => _OrderSummary(
                      symbol: widget.symbol,
                      side: _side,
                      view: _evaluate(),
                    ),
                  ),
                  if (_submitError != null) ...[
                    const SizedBox(height: 12),
                    _InlineError(message: _submitError!),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ListenableBuilder(
                listenable: _live,
                builder: (context, _) {
                  final view = _evaluate();
                  final canSubmit = !_submitting && view.quantity != null && view.orderError == null;
                  return SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: sideColor, foregroundColor: Colors.white),
                      onPressed: canSubmit ? _submit : null,
                      child: _submitting
                          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(
                              view.quantity == null
                                  ? '${_side.label} ${widget.symbol}'
                                  : '${_side.label} ${pluralize(view.quantity!, 'share')} of ${widget.symbol}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstrumentHeader extends StatelessWidget {
  const _InstrumentHeader({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(symbol, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    StockUniverse.bySymbol(symbol).name,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            QuoteBuilder(
              symbol: symbol,
              builder: (context, quote) {
                final color = MarketColors.of(context).forSign(quote.change.paise.sign);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    PriceFlash(
                      quote: quote,
                      child: Text(
                        quote.ltp.format(),
                        style: theme.textTheme.headlineSmall!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${quote.change.format(symbol: false, signed: true)} (${quote.changePercent.format()})',
                      style: theme.textTheme.bodyMedium!.merge(tabularFigures).copyWith(color: color),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.error,
    required this.onStep,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String? error;
  final ValueChanged<int> onStep;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('quantity-field'),
      controller: controller,
      autofocus: false,
      // Signed/decimal keys stay enabled on purpose: invalid input gets an
      // explicit inline message instead of being silently swallowed.
      keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
      inputFormatters: [LengthLimitingTextInputFormatter(12)],
      textInputAction: TextInputAction.done,
      style: Theme.of(context).textTheme.titleMedium!.merge(tabularFigures),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: 'Quantity',
        helperText: 'Whole shares',
        errorText: error,
        border: const OutlineInputBorder(),
        prefixIcon: IconButton(
          tooltip: 'Decrease quantity',
          icon: const Icon(Icons.remove),
          onPressed: () => onStep(-1),
        ),
        suffixIcon: IconButton(
          tooltip: 'Increase quantity',
          icon: const Icon(Icons.add),
          onPressed: () => onStep(1),
        ),
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.symbol, required this.side, required this.view});

  final String symbol;
  final OrderSide side;
  final _TicketView view;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final quote = deps.quotes.quoteOf(symbol);
    final portfolio = deps.portfolio.portfolio;
    final held = portfolio.heldQuantity(symbol);
    final value = view.orderValue;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              children: [
                LabelValueRow(
                  label: 'Market price (LTP)',
                  value: PriceFlash(
                    quote: quote,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(quote.ltp.format()),
                  ),
                ),
                LabelValueRow.text(
                  label: 'Est. order value',
                  value: value == null ? '—' : value.format(),
                  emphasize: true,
                ),
                const Divider(height: 16),
                if (side == OrderSide.buy) ...[
                  LabelValueRow.text(label: 'Available balance', value: portfolio.balance.format()),
                  if (value != null && view.orderError == null)
                    LabelValueRow.text(label: 'Balance after order', value: (portfolio.balance - value).format()),
                ] else ...[
                  LabelValueRow.text(label: 'Shares held', value: '$held'),
                  if (view.quantity != null && view.orderError == null)
                    LabelValueRow.text(label: 'Shares after order', value: '${held - view.quantity!}'),
                ],
              ],
            ),
          ),
        ),
        if (view.orderError != null) ...[
          const SizedBox(height: 12),
          _InlineError(message: view.orderError!),
        ],
        const SizedBox(height: 12),
        Text(
          'Market order: fills at the LTP at the moment you submit, so the final value may differ slightly from this estimate.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: scheme.error.withValues(alpha: 0.6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: TextStyle(color: scheme.onErrorContainer))),
          ],
        ),
      ),
    );
  }
}
