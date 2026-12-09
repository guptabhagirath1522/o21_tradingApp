import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../../../core/money/percent.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../trading/presentation/order_ticket_screen.dart';
import '../domain/stock.dart';
import 'feed_status_button.dart';
import 'quote_row.dart';



class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Stock> get _filteredStocks {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return StockUniverse.all;
    return [
      for (final s in StockUniverse.all)
        if (s.symbol.toLowerCase().contains(q) || s.name.toLowerCase().contains(q)) s,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final stocks = _filteredStocks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 6),
          FeedStatusButton(),
          SizedBox(width: 12),
        ],
      ),
      body: CustomScrollView(
        key: const PageStorageKey('market-list'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SearchPill(
                    controller: _search,
                    query: _query,
                    onChanged: (v) => setState(() => _query = v),
                    onClear: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
                  const SizedBox(height: 12),
                  const _HeroPortfolioCard(),
                  const SizedBox(height: 12),
                  const _MarketPulseCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Live Equities',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        '${stocks.length} of ${StockUniverse.all.length}',
                        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (stocks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No matching stocks',
                message: 'Try searching by NSE symbol or company name.',
                action: OutlinedButton(
                  onPressed: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                  child: const Text('Clear search'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      const QuoteColumnHeader(showDayRange: true),
                      const Divider(),
                      for (var i = 0; i < stocks.length; i++) ...[
                        if (i > 0) const Divider(indent: 64),
                        QuoteRow(
                          key: ValueKey(stocks[i].symbol),
                          symbol: stocks[i].symbol,
                          showDayRange: true,
                          onTap: () => openOrderTicket(context, stocks[i].symbol),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search stocks...',
          hintStyle: TextStyle(color: muted, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: muted),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close_rounded, size: 18, color: muted),
                  onPressed: onClear,
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }
}

class _HeroPortfolioCard extends StatefulWidget {
  const _HeroPortfolioCard();

  @override
  State<_HeroPortfolioCard> createState() => _HeroPortfolioCardState();
}

class _HeroPortfolioCardState extends State<_HeroPortfolioCard> {
  late final Listenable _listenables = Listenable.merge([
    AppScope.of(context).portfolio,
    AppScope.of(context).quotes.listenableFor(StockUniverse.symbols),
  ]);

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _listenables,
      builder: (context, _) {
        final portfolio = deps.portfolio.portfolio;
        var holdingsValue = Money.zero;
        var invested = Money.zero;
        for (final h in portfolio.holdings.values) {
          invested += h.invested;
          holdingsValue += h.currentValue(deps.quotes.quoteOf(h.symbol).ltp);
        }
        final totalNetWorth = portfolio.balance + holdingsValue;
        final pnl = holdingsValue - invested;
        final pnlPct = Percent.ratio(pnl, invested);

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.heroBg,
            borderRadius: BorderRadius.circular(22),
            border: palette.isDark ? Border.all(color: palette.cardBorder) : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total portfolio',
                      style: theme.textTheme.labelMedium?.copyWith(color: palette.heroMuted),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        totalNetWorth.format(),
                        style: theme.textTheme.headlineSmall!.merge(tabularFigures).copyWith(
                              color: palette.heroFg,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Cash ${portfolio.balance.format()}',
                          style: theme.textTheme.bodySmall!.merge(tabularFigures).copyWith(color: palette.heroMuted),
                        ),
                        if (portfolio.holdings.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: colors.forSign(pnl.paise.sign).withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${pnl.format(signed: true)} (${pnlPct.format()})',
                              style: theme.textTheme.labelSmall!.merge(tabularFigures).copyWith(
                                    color: colors.forSign(pnl.paise.sign),
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: () => deps.currentTab.value = HomeTab.holdings,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      portfolio.holdings.isEmpty ? 'Holdings' : 'Analytics',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, size: 16),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MarketPulseCard extends StatefulWidget {
  const _MarketPulseCard();

  @override
  State<_MarketPulseCard> createState() => _MarketPulseCardState();
}

class _MarketPulseCardState extends State<_MarketPulseCard> {
  late final Listenable _allQuotes = AppScope.of(context).quotes.listenableFor(StockUniverse.symbols);

  @override
  Widget build(BuildContext context) {
    final quotes = AppScope.of(context).quotes;
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder),
      ),
      child: ListenableBuilder(
        listenable: _allQuotes,
        builder: (context, _) {
          var up = 0, down = 0;
          var sumPct = 0.0;
          for (final symbol in quotes.symbols) {
            final q = quotes.quoteOf(symbol);
            final sign = q.change.paise.sign;
            if (sign > 0) up++;
            if (sign < 0) down++;
            sumPct += q.changePercent.basisPoints / 100.0;
          }
          final avgPct = quotes.symbols.isEmpty ? 0.0 : sumPct / quotes.symbols.length;
          final flat = quotes.symbols.length - up - down;
          final indexColor = colors.forSign(avgPct > 0.005 ? 1 : (avgPct < -0.005 ? -1 : 0));

          final histories = [for (final s in quotes.symbols) quotes.priceHistory(s)];
          final len = histories.fold<int>(48, (m, h) => h.length < m ? h.length : m);
          final series = <double>[];
          for (var i = 0; i < len; i++) {
            var pointPct = 0.0;
            var count = 0;
            for (var sIdx = 0; sIdx < quotes.symbols.length; sIdx++) {
              final symbol = quotes.symbols.elementAt(sIdx);
              final ref = quotes.quoteOf(symbol).previousClose.paise;
              final list = histories[sIdx];
              final offset = list.length - len + i;
              if (ref > 0 && offset >= 0 && offset < list.length) {
                pointPct += ((list[offset].paise - ref) / ref) * 100.0;
                count++;
              }
            }
            series.add(count == 0 ? 0.0 : pointPct / count);
          }

          final signPrefix = avgPct > 0 ? '+' : '';
          final badge = '$signPrefix${avgPct.toStringAsFixed(2)}%';
          final labelStyle = theme.textTheme.labelMedium!.merge(tabularFigures);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Market Statistics',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: palette.pillBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Live Index',
                      style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              PriceAreaChart(
                values: series.isEmpty ? const [0.0, 0.0] : series,
                lineColor: avgPct >= 0 ? colors.up : colors.down,
                baseline: 0,
                badgeText: badge,
                height: 118,
                yFormatter: (v) => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(2)}%',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('$up advancing', style: labelStyle.copyWith(color: colors.up, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (flat > 0) Text('$flat flat', style: labelStyle.copyWith(color: colors.muted)),
                  if (flat > 0) const Spacer(),
                  Text('$down declining', style: labelStyle.copyWith(color: colors.down, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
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
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Avg move $badge',
                  style: theme.textTheme.labelSmall!.merge(tabularFigures).copyWith(color: indexColor),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
