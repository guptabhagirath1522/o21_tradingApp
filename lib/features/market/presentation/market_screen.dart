import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../trading/presentation/order_ticket_screen.dart';
import '../domain/stock.dart';
import 'feed_status_button.dart';
import 'quote_row.dart';

/// Live overview of every instrument the feed publishes.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final symbols = StockUniverse.symbols;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: const [FeedStatusButton(), SizedBox(width: 8)],
      ),
      body: Column(
        children: [
          const _MarketBreadth(),
          const QuoteColumnHeader(showDayRange: true),
          const Divider(),
          Expanded(
            child: ListView.separated(
              key: const PageStorageKey('market-list'),
              itemCount: symbols.length,
              separatorBuilder: (_, _) => const Divider(indent: 16),
              itemBuilder: (context, index) {
                final symbol = symbols[index];
                return QuoteRow(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  showDayRange: true,
                  onTap: () => openOrderTicket(context, symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Advancers vs decliners across the universe, as counts and a split bar.
class _MarketBreadth extends StatefulWidget {
  const _MarketBreadth();

  @override
  State<_MarketBreadth> createState() => _MarketBreadthState();
}

class _MarketBreadthState extends State<_MarketBreadth> {
  late final Listenable _allQuotes = AppScope.of(context).quotes.listenableFor(StockUniverse.symbols);

  @override
  Widget build(BuildContext context) {
    final quotes = AppScope.of(context).quotes;
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: ListenableBuilder(
        listenable: _allQuotes,
        builder: (context, _) {
          var up = 0, down = 0;
          for (final symbol in quotes.symbols) {
            final sign = quotes.quoteOf(symbol).change.paise.sign;
            if (sign > 0) up++;
            if (sign < 0) down++;
          }
          final flat = quotes.symbols.length - up - down;
          final label = theme.textTheme.labelMedium!.merge(tabularFigures);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('$up advancing', style: label.copyWith(color: colors.up)),
                  const Spacer(),
                  if (flat > 0) Text('$flat flat', style: label.copyWith(color: colors.muted)),
                  const Spacer(),
                  Text('$down declining', style: label.copyWith(color: colors.down)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: Row(
                    children: [
                      if (up > 0) Expanded(flex: up, child: ColoredBox(color: colors.up)),
                      if (flat > 0) Expanded(flex: flat, child: ColoredBox(color: colors.muted)),
                      if (down > 0) Expanded(flex: down, child: ColoredBox(color: colors.down)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
