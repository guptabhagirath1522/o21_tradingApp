import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';
import '../../../core/result.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/label_value_row.dart';
import '../../../shared/widgets/price_flash.dart';
import '../../../shared/widgets/quote_builder.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../market/domain/stock.dart';
import '../domain/holding.dart';
import '../domain/order.dart';
import '../domain/order_validation.dart';
import 'order_confirmation_screen.dart';

Future<void> openOrderTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side),
  ),
);

enum _ChartStyle { line, candles }


class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

typedef _TicketView = ({
  int? quantity,
  String? quantityError,
  Money? orderValue,
  String? orderError,
});

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late OrderSide _side = widget.initialSide;
  _ChartStyle _chartStyle = _ChartStyle.line;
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
      return (
        quantity: null,
        quantityError: parsed.error,
        orderValue: null,
        orderError: null,
      );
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

  void _setQuantity(int value) {
    final clamped = value.clamp(1, AppConfig.maxOrderQuantity);
    _quantity.value = TextEditingValue(
      text: '$clamped',
      selection: TextSelection.collapsed(offset: '$clamped'.length),
    );
    _clearSubmitError();
  }

  void _step(int delta) {
    final current = parseQuantity(_quantity.text).quantity ?? 0;
    _setQuantity(current + delta);
  }

  void _clearSubmitError() {
    if (_submitError != null) setState(() => _submitError = null);
  }

  Future<void> _submit() async {
    final view = _evaluate();
    final quantity = view.quantity;
    if (quantity == null || view.orderError != null || _submitting) return;
    FocusScope.of(context).unfocus();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmOrderDialog(
        symbol: widget.symbol,
        side: _side,
        quantity: quantity,
      ),
    );
    if (confirmed != true || !mounted) return;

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
          MaterialPageRoute<void>(
            builder: (_) => OrderConfirmationScreen(order: order),
          ),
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
    final palette = AppPalette.of(context);
    final sideColor = _side == OrderSide.buy ? colors.up : colors.down;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_side.label} ${widget.symbol}'),
        actions: const [ThemeToggleButton(), SizedBox(width: 12)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  _InstrumentChartCard(
                    symbol: widget.symbol,
                    chartStyle: _chartStyle,
                    onStyleChanged: (style) =>
                        setState(() => _chartStyle = style),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _OrderSideSelector(
                          selected: _side,
                          onChanged: (side) => setState(() {
                            _side = side;
                            _submitError = null;
                          }),
                        ),
                        const SizedBox(height: 16),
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
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final preset in const [1, 5, 10, 25])
                              ActionChip(
                                label: Text(
                                  '$preset',
                                  style: tabularFigures.copyWith(fontSize: 12),
                                ),
                                backgroundColor: palette.pillBg.withValues(
                                  alpha: 0.5,
                                ),
                                side: BorderSide(color: palette.cardBorder),
                                shape: const StadiumBorder(),
                                onPressed: () => _setQuantity(preset),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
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
                  final canSubmit =
                      !_submitting &&
                      view.quantity != null &&
                      view.orderError == null;
                  return SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: sideColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: canSubmit ? _submit : null,
                      child: _submitting
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              view.quantity == null
                                  ? '${_side.label} ${widget.symbol}'
                                  : '${_side.label} ${pluralize(view.quantity!, 'share')} of ${widget.symbol}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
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

class _InstrumentChartCard extends StatelessWidget {
  const _InstrumentChartCard({
    required this.symbol,
    required this.chartStyle,
    required this.onStyleChanged,
  });

  final String symbol;
  final _ChartStyle chartStyle;
  final ValueChanged<_ChartStyle> onStyleChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final deps = AppScope.of(context);
    final stock = StockUniverse.bySymbol(symbol);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StockAvatar(symbol: symbol, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      stock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              QuoteBuilder(
                symbol: symbol,
                builder: (context, quote) {
                  final color = MarketColors.of(context)
                      .forSign(quote.change.paise.sign);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PriceFlash(
                        quote: quote,
                        child: Text(
                          quote.ltp.format(),
                          style: theme.textTheme.titleLarge!
                              .merge(tabularFigures)
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${quote.change.format(symbol: false, signed: true)} (${quote.changePercent.format()})',
                        style: theme.textTheme.bodySmall!
                            .merge(tabularFigures)
                            .copyWith(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Price Chart',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              _ChartToggle(style: chartStyle, onChanged: onStyleChanged),
            ],
          ),
          const SizedBox(height: 10),
          QuoteBuilder(
            symbol: symbol,
            builder: (context, quote) {
              final colors = MarketColors.of(context);
              final lineColor = quote.change.isNegative
                  ? colors.down
                  : colors.up;
              return Column(
                children: [
                  if (chartStyle == _ChartStyle.line)
                    PriceAreaChart(
                      values: [
                        for (final p in deps.quotes.priceHistory(symbol))
                          p.paise / 100.0,
                      ],
                      lineColor: lineColor,
                      baseline: quote.previousClose.paise / 100.0,
                      badgeText:
                          '${quote.change.format(signed: true)} (${quote.changePercent.format()})',
                      height: 158,
                      yFormatter: (v) => '₹${v.toStringAsFixed(0)}',
                    )
                  else
                    CandlestickChart(
                      candles: deps.quotes.candlesOf(symbol),
                      height: 158,
                    ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: deps.portfolio,
                    builder: (context, _) {
                      final holding = deps.portfolio.portfolio.holdings[symbol];
                      return _StatisticsStrip(
                        previousClose: quote.previousClose,
                        dayHigh: quote.dayHigh,
                        dayLow: quote.dayLow,
                        holding: holding,
                        ltp: quote.ltp,
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChartToggle extends StatelessWidget {
  const _ChartToggle({required this.style, required this.onChanged});

  final _ChartStyle style;
  final ValueChanged<_ChartStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.pillBg.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in [
            (style: _ChartStyle.line, label: 'Line'),
            (style: _ChartStyle.candles, label: 'Candles'),
          ])
            GestureDetector(
              onTap: () => onChanged(item.style),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: style == item.style
                      ? palette.heroBg
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: style == item.style
                        ? palette.heroFg
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatisticsStrip extends StatelessWidget {
  const _StatisticsStrip({
    required this.previousClose,
    required this.dayHigh,
    required this.dayLow,
    required this.holding,
    required this.ltp,
  });

  final Money previousClose;
  final Money dayHigh;
  final Money dayLow;
  final Holding? holding;
  final Money ltp;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.pageBg.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatCell(
              label: 'Prev Close',
              value: previousClose.format(),
            ),
          ),
          Expanded(
            child: _StatCell(label: 'Day High', value: dayHigh.format()),
          ),
          Expanded(
            child: _StatCell(label: 'Day Low', value: dayLow.format()),
          ),
          if (holding != null)
            Expanded(
              child: _StatCell(
                label: 'Your P&L',
                value: holding!.pnl(ltp).format(signed: true),
                valueColor: colors.forSign(holding!.pnl(ltp).paise.sign),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.labelMedium!
                .merge(tabularFigures)
                .copyWith(fontWeight: FontWeight.w700, color: valueColor),
          ),
        ),
      ],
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
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      inputFormatters: [LengthLimitingTextInputFormatter(12)],
      textInputAction: TextInputAction.done,
      style: Theme.of(context).textTheme.titleMedium!.merge(tabularFigures),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: 'Quantity',
        helperText: 'Whole shares',
        errorText: error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
  const _OrderSummary({
    required this.symbol,
    required this.side,
    required this.view,
  });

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
    final palette = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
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
                LabelValueRow.text(
                  label: 'Available balance',
                  value: portfolio.balance.format(),
                ),
                if (value != null && view.orderError == null)
                  LabelValueRow.text(
                    label: 'Balance after order',
                    value: (portfolio.balance - value).format(),
                  ),
              ] else ...[
                LabelValueRow.text(label: 'Shares held', value: '$held'),
                if (view.quantity != null && view.orderError == null)
                  LabelValueRow.text(
                    label: 'Shares after order',
                    value: '${held - view.quantity!}',
                  ),
              ],
            ],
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

class _OrderSideSelector extends StatelessWidget {
  const _OrderSideSelector({required this.selected, required this.onChanged});

  final OrderSide selected;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);

    Widget buildSide(OrderSide side, IconData icon) {
      final isSelected = selected == side;
      final base = side == OrderSide.buy ? colors.up : colors.down;
      return Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onChanged(side),
            borderRadius: BorderRadius.circular(13),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? base : base.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isSelected ? base : base.withValues(alpha: 0.45),
                  width: isSelected ? 1.5 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: base.withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: isSelected ? Colors.white : base),
                  const SizedBox(width: 7),
                  Text(
                    side.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : base,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        buildSide(OrderSide.buy, Icons.add_shopping_cart_rounded),
        const SizedBox(width: 8),
        buildSide(OrderSide.sell, Icons.sell_outlined),
      ],
    );
  }
}

class _ConfirmOrderDialog extends StatelessWidget {
  const _ConfirmOrderDialog({
    required this.symbol,
    required this.side,
    required this.quantity,
  });

  final String symbol;
  final OrderSide side;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = side == OrderSide.buy ? colors.up : colors.down;

    return AlertDialog(
      title: Row(
        children: [
          StockAvatar(symbol: symbol, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Confirm ${side.label} Order',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: QuoteBuilder(
        symbol: symbol,
        builder: (context, quote) {
          final estValue = quote.ltp.times(quantity);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabelValueRow.text(label: 'Stock', value: symbol),
              LabelValueRow.text(
                label: 'Side',
                value: side.label,
                valueColor: sideColor,
              ),
              LabelValueRow.text(label: 'Quantity', value: '$quantity'),
              LabelValueRow.text(
                label: 'Market price (LTP)',
                value: quote.ltp.format(),
              ),
              const Divider(height: 14),
              LabelValueRow.text(
                label: 'Est. order value',
                value: estValue.format(),
                emphasize: true,
              ),
              const SizedBox(height: 8),
              Text(
                'Order executes at the live LTP at the moment you confirm.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: sideColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text('Confirm ${side.label}'),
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
          color: scheme.errorContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.error.withValues(alpha: 0.6)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
