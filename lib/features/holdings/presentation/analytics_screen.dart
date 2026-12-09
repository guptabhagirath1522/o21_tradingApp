import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../../../core/money/percent.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/label_value_row.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../market/presentation/feed_status_button.dart';
import '../../trading/domain/holding.dart';
import '../../trading/domain/order.dart';
import '../../trading/presentation/order_ticket_screen.dart';

Future<void> openAnalyticsScreen(BuildContext context, {int initialTab = 0}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AnalyticsScreen(initialTab: initialTab)),
    );

enum _AnalyticsTab {
  portfolio('Portfolio', Icons.pie_chart_outline_rounded),
  performance('Performance', Icons.show_chart_rounded),
  winLoss('Win/Loss', Icons.assessment_outlined),
  dailyPnl('Daily P&L', Icons.bar_chart_rounded);

  const _AnalyticsTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

const List<Color> _sliceColors = [
  Color(0xFF16D66B),
  Color(0xFF3B82F6),
  Color(0xFFF59E0B),
  Color(0xFFEC4899),
  Color(0xFF8B5CF6),
  Color(0xFF06B6D4),
  Color(0xFF10B981),
  Color(0xFFF97316),
  Color(0xFF6366F1),
  Color(0xFFEF4444),
];

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late _AnalyticsTab _tab = _AnalyticsTab.values[widget.initialTab.clamp(0, _AnalyticsTab.values.length - 1)];
  late Listenable _live = AppScope.of(context).portfolio;
  Set<String> _boundSymbols = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebind();
  }

  void _rebind() {
    final deps = AppScope.of(context);
    final symbols = deps.portfolio.portfolio.holdings.keys.toSet();
    if (_boundSymbols.length == symbols.length && _boundSymbols.containsAll(symbols)) {
      return;
    }
    _boundSymbols = symbols;
    _live = Listenable.merge([
      deps.portfolio,
      if (symbols.isNotEmpty) deps.quotes.listenableFor(symbols),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 6),
          FeedStatusButton(),
          SizedBox(width: 12),
        ],
      ),
      body: ListenableBuilder(
        listenable: deps.portfolio,
        builder: (context, _) {
          _rebind();
          final portfolio = deps.portfolio.portfolio;
          final holdings = portfolio.holdings.values.toList();

          return Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: palette.cardBorder)),
                ),
                child: Row(
                  children: [
                    for (final tab in _AnalyticsTab.values)
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _tab = tab),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  width: 2.5,
                                  color: _tab == tab ? palette.accent : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  tab.icon,
                                  size: 20,
                                  color: _tab == tab
                                      ? (palette.isDark ? palette.accent : theme.colorScheme.onSurface)
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    tab.label,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: _tab == tab ? FontWeight.w700 : FontWeight.w500,
                                      color: _tab == tab
                                          ? theme.colorScheme.onSurface
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: holdings.isEmpty && portfolio.orders.isEmpty
                    ? EmptyState(
                        icon: Icons.analytics_outlined,
                        title: 'No purchased stocks yet',
                        message: 'Buy stocks from Market or Watchlists to unlock portfolio charts and P&L analytics.',
                        action: FilledButton.icon(
                          onPressed: () {
                            deps.currentTab.value = HomeTab.market;
                            Navigator.of(context).popUntil((r) => r.isFirst);
                          },
                          icon: const Icon(Icons.show_chart_rounded),
                          label: const Text('Explore market'),
                        ),
                      )
                    : ListenableBuilder(
                        listenable: _live,
                        builder: (context, _) {
                          final currentHoldings = deps.portfolio.portfolio.holdings.values.toList();
                          return switch (_tab) {
                            _AnalyticsTab.portfolio => _PortfolioTab(holdings: currentHoldings),
                            _AnalyticsTab.performance => _PerformanceTab(holdings: currentHoldings),
                            _AnalyticsTab.winLoss => _WinLossTab(holdings: currentHoldings),
                            _AnalyticsTab.dailyPnl => _DailyPnlTab(holdings: currentHoldings),
                          };
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PortfolioTab extends StatelessWidget {
  const _PortfolioTab({required this.holdings});

  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);

    if (holdings.isEmpty) {
      return const EmptyState(
        icon: Icons.pie_chart_outline_rounded,
        title: 'No open holdings',
        message: 'Your active stock allocation will appear here once you hold shares.',
      );
    }

    final valued = [
      for (final h in holdings)
        (holding: h, value: h.currentValue(deps.quotes.quoteOf(h.symbol).ltp), ltp: deps.quotes.quoteOf(h.symbol).ltp),
    ]..sort((a, b) => b.value.compareTo(a.value));

    final totalValue = valued.fold<Money>(Money.zero, (s, e) => s + e.value);
    final slices = <DonutSlice>[
      for (var i = 0; i < valued.length; i++)
        (
          label: valued[i].holding.symbol,
          value: valued[i].value.paise.toDouble(),
          color: _sliceColors[i % _sliceColors.length],
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Portfolio Allocation', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          'Live weight of each purchased stock by market value',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            children: [
              AllocationDonutChart(
                slices: slices,
                centerTitle: pluralize(holdings.length, 'stock'),
                centerValue: totalValue.format(),
                size: 168,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < valued.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _sliceColors[i % _sliceColors.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${valued[i].holding.symbol} ${Percent.ratio(valued[i].value, totalValue).format(signed: false)}',
                          style: theme.textTheme.labelSmall!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < valued.length; i++) ...[
                if (i > 0) const Divider(indent: 62),
                InkWell(
                  onTap: () => openOrderTicket(context, valued[i].holding.symbol),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        StockAvatar(symbol: valued[i].holding.symbol, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                valued[i].holding.symbol,
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${valued[i].holding.quantity} shares · ${Percent.ratio(valued[i].value, totalValue).format(signed: false)} weight',
                                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              valued[i].value.format(),
                              style: theme.textTheme.titleSmall!
                                  .merge(tabularFigures)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              valued[i].holding.pnl(valued[i].ltp).format(signed: true),
                              style: theme.textTheme.bodySmall!.merge(tabularFigures).copyWith(
                                    color: colors.forSign(valued[i].holding.pnl(valued[i].ltp).paise.sign),
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PerformanceTab extends StatelessWidget {
  const _PerformanceTab({required this.holdings});

  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);
    final portfolio = deps.portfolio.portfolio;

    var invested = Money.zero;
    var currentValue = Money.zero;
    for (final h in holdings) {
      invested += h.invested;
      currentValue += h.currentValue(deps.quotes.quoteOf(h.symbol).ltp);
    }
    final unrealizedPnl = currentValue - invested;
    final unrealizedPct = Percent.ratio(unrealizedPnl, invested);
    final realizedPnl = portfolio.orders.fold<Money>(
      Money.zero,
      (sum, o) => sum + (o.realizedPnl ?? Money.zero),
    );

    final series = <double>[];
    if (holdings.isNotEmpty) {
      final histories = [for (final h in holdings) deps.quotes.priceHistory(h.symbol)];
      final len = histories.fold<int>(48, (m, list) => list.length < m ? list.length : m);
      for (var i = 0; i < len; i++) {
        var totalPaise = 0;
        for (var hIdx = 0; hIdx < holdings.length; hIdx++) {
          final list = histories[hIdx];
          final offset = list.length - len + i;
          if (offset >= 0 && offset < list.length) {
            totalPaise += list[offset].paise * holdings[hIdx].quantity;
          }
        }
        series.add(totalPaise / 100.0);
      }
    }

    final trendColor = unrealizedPnl.isNegative ? colors.down : colors.up;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Portfolio Performance', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          'Live valuation trend of your purchased holdings',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
              Text(
                'Portfolio Trend',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (series.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Text(
                    'Hold stocks to view live portfolio trend',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                )
              else
                PriceAreaChart(
                  values: series,
                  lineColor: trendColor,
                  baseline: invested.paise / 100.0,
                  badgeText: '${unrealizedPnl.format(signed: true)} (${unrealizedPct.format()})',
                  height: 184,
                  yFormatter: (v) => '₹${v.toStringAsFixed(0)}',
                ),
            ],
          ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Performance Metrics', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              LabelValueRow.text(
                label: 'Total Return',
                value: unrealizedPct.format(),
                valueColor: colors.forSign(unrealizedPnl.paise.sign),
                emphasize: true,
              ),
              LabelValueRow.text(label: 'Invested Capital', value: invested.format()),
              LabelValueRow.text(label: 'Current Value', value: currentValue.format()),
              LabelValueRow.text(
                label: 'Unrealised P&L',
                value: unrealizedPnl.format(signed: true),
                valueColor: colors.forSign(unrealizedPnl.paise.sign),
              ),
              LabelValueRow.text(
                label: 'Realised P&L (Sells)',
                value: realizedPnl.format(signed: true),
                valueColor: colors.forSign(realizedPnl.paise.sign),
              ),
              LabelValueRow.text(label: 'Available Cash', value: portfolio.balance.format()),
            ],
          ),
        ),
      ],
    );
  }
}

class _WinLossTab extends StatelessWidget {
  const _WinLossTab({required this.holdings});

  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);
    final orders = deps.portfolio.portfolio.orders;

    var winningCount = 0;
    var losingCount = 0;
    var flatCount = 0;
    var grossGains = Money.zero;
    var grossLosses = Money.zero;

    for (final h in holdings) {
      final pnl = h.pnl(deps.quotes.quoteOf(h.symbol).ltp);
      if (pnl.isPositive) {
        winningCount++;
        grossGains += pnl;
      } else if (pnl.isNegative) {
        losingCount++;
        grossLosses += pnl.abs();
      } else {
        flatCount++;
      }
    }

    final closedSells = [for (final o in orders) if (o.side == OrderSide.sell && o.realizedPnl != null) o];
    final wonSells = closedSells.where((o) => o.realizedPnl!.isPositive).length;
    final totalEvaluated = winningCount + losingCount;
    final winRate = totalEvaluated == 0 ? 0.0 : (winningCount / totalEvaluated) * 100.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Win / Loss Breakdown', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          'Profitable vs losing open positions & closed trades',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Row(
            children: [
              AllocationDonutChart(
                slices: [
                  (label: 'Winners', value: winningCount.toDouble(), color: colors.up),
                  (label: 'Losers', value: losingCount.toDouble(), color: colors.down),
                  if (flatCount > 0) (label: 'Flat', value: flatCount.toDouble(), color: colors.muted),
                ],
                centerTitle: 'Win Rate',
                centerValue: '${winRate.toStringAsFixed(0)}%',
                size: 138,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendMetric(label: 'Winning stocks', value: '$winningCount', color: colors.up),
                    const SizedBox(height: 10),
                    _LegendMetric(label: 'Losing stocks', value: '$losingCount', color: colors.down),
                    const SizedBox(height: 10),
                    _LegendMetric(
                      label: 'Closed sells won',
                      value: '$wonSells / ${closedSells.length}',
                      color: palette.accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gain vs Loss Totals', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              LabelValueRow.text(label: 'Gross Unrealised Gains', value: '+${grossGains.format()}', valueColor: colors.up),
              LabelValueRow.text(label: 'Gross Unrealised Losses', value: '-${grossLosses.format()}', valueColor: colors.down),
              LabelValueRow.text(
                label: 'Net Open P&L',
                value: (grossGains - grossLosses).format(signed: true),
                valueColor: colors.forSign((grossGains - grossLosses).paise.sign),
                emphasize: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendMetric extends StatelessWidget {
  const _LegendMetric({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              Text(
                value,
                style: theme.textTheme.titleSmall!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyPnlTab extends StatelessWidget {
  const _DailyPnlTab({required this.holdings});

  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);

    if (holdings.isEmpty) {
      return const EmptyState(
        icon: Icons.bar_chart_rounded,
        title: 'No holdings for Daily P&L',
        message: 'Purchase stocks to track per-stock gains and losses here.',
      );
    }

    final rows = [
      for (final h in holdings)
        (
          holding: h,
          pnl: h.pnl(deps.quotes.quoteOf(h.symbol).ltp),
          pct: h.pnlPercent(deps.quotes.quoteOf(h.symbol).ltp),
        ),
    ]..sort((a, b) => b.pnl.compareTo(a.pnl));

    final best = rows.first;
    final worst = rows.last;
    final totalPnl = rows.fold<Money>(Money.zero, (s, r) => s + r.pnl);

    final bars = <BarDatum>[
      for (final r in rows)
        (
          label: r.holding.symbol,
          value: r.pnl.paise / 100.0,
          valueLabel: r.pnl.format(signed: true),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Gains & Losses by Stock', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          'Live unrealised P&L across each purchased stock',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
            children: [
              Text(
                'Stock Gain / Loss (₹)',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              DivergingBarChart(bars: bars, height: 220),
            ],
          ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Position Summary', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              LabelValueRow.text(
                label: 'Best Performer',
                value: '${best.holding.symbol} (${best.pnl.format(signed: true)})',
                valueColor: colors.forSign(best.pnl.paise.sign),
              ),
              LabelValueRow.text(
                label: 'Worst Performer',
                value: '${worst.holding.symbol} (${worst.pnl.format(signed: true)})',
                valueColor: colors.forSign(worst.pnl.paise.sign),
              ),
              const Divider(height: 14),
              LabelValueRow.text(
                label: 'Total Holdings P&L',
                value: totalPnl.format(signed: true),
                valueColor: colors.forSign(totalPnl.paise.sign),
                emphasize: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
