import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/fitted_text.dart';
import '../../../shared/widgets/price_flash.dart';
import '../../../shared/widgets/quote_builder.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../../trading/domain/holding.dart';



class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.holding, this.onTap});

  final Holding holding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final small = theme.textTheme.bodySmall!.merge(tabularFigures).copyWith(color: muted);

    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.cardBorder))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              StockAvatar(symbol: holding.symbol, size: 38),
              const SizedBox(width: 11),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(holding.symbol, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    FittedText(
                      'Qty ${holding.quantity} · Avg ${holding.averagePrice.format()}',
                      style: small,
                      alignment: Alignment.centerLeft,
                    ),
                    const SizedBox(height: 1),
                    FittedText(
                      'Invested ${holding.invested.format()}',
                      style: small,
                      alignment: Alignment.centerLeft,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: QuoteBuilder(
                  symbol: holding.symbol,
                  builder: (context, quote) {
                    final pnl = holding.pnl(quote.ltp);
                    final color = MarketColors.of(context).forSign(pnl.paise.sign);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedText(
                          '${pnl.format(signed: true)} (${holding.pnlPercent(quote.ltp).format()})',
                          style: theme.textTheme.titleSmall!
                              .merge(tabularFigures)
                              .copyWith(color: color, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        PriceFlash(
                          quote: quote,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          child: FittedText(
                            'LTP ${quote.ltp.format()}',
                            style: small.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 1),
                        FittedText('Value ${holding.currentValue(quote.ltp).format()}', style: small),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
