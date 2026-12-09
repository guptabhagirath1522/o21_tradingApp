import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/price_flash.dart';
import '../../../shared/widgets/quote_builder.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../domain/quote.dart';
import '../domain/stock.dart';


const double _ltpWidth = 104;
const double _changeWidth = 84;




class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.showDayRange = false,
  });

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool showDayRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stock = StockUniverse.bySymbol(symbol);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(leading == null ? 14 : 4, 10, 14, 10),
        child: Row(
          children: [
            ?leading,
            StockAvatar(symbol: symbol, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stock.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            QuoteBuilder(
              symbol: symbol,
              builder: (context, quote) => _QuoteCells(quote: quote, showDayRange: showDayRange),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteCells extends StatelessWidget {
  const _QuoteCells({required this.quote, required this.showDayRange});

  final Quote quote;
  final bool showDayRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final changeColor = colors.forSign(quote.change.paise.sign);
    final small = theme.textTheme.bodySmall!.merge(tabularFigures);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: _ltpWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceFlash(
                quote: quote,
                child: Text(
                  quote.ltp.format(symbol: false),
                  style: theme.textTheme.titleSmall!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (showDayRange)
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${quote.dayLow.format(symbol: false)} – ${quote.dayHigh.format(symbol: false)}',
                      maxLines: 1,
                      style: small.copyWith(fontSize: 10, color: colors.muted),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: _changeWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                quote.change.format(symbol: false, signed: true),
                style: small.copyWith(color: changeColor, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: changeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  quote.changePercent.format(),
                  style: small.copyWith(color: changeColor, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class QuoteColumnHeader extends StatelessWidget {
  const QuoteColumnHeader({super.key, this.leadingLabel = 'Symbol', this.showDayRange = false});

  final String leadingLabel;
  final bool showDayRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: [
          Expanded(child: Text(leadingLabel.toUpperCase(), style: style)),
          SizedBox(
            width: _ltpWidth,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(showDayRange ? 'LTP ₹ · RANGE' : 'LTP ₹', style: style, textAlign: TextAlign.end),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(width: _changeWidth, child: Text('CHG · %', style: style, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
