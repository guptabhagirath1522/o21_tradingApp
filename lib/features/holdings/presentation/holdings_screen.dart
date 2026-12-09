import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../market/presentation/feed_status_button.dart';
import '../../trading/domain/holding.dart';
import '../../trading/presentation/order_ticket_screen.dart';
import '../application/holdings_view_model.dart';
import 'analytics_screen.dart';
import 'holding_row.dart';
import 'portfolio_summary_card.dart';

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  late final HoldingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final deps = AppScope.of(context);
    _viewModel = HoldingsViewModel(portfolio: deps.portfolio, quotes: deps.quotes);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          const ThemeToggleButton(),
          const SizedBox(width: 6),
          const FeedStatusButton(),
          ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) => _SortMenu(
              sort: _viewModel.sort,
              onSelected: _viewModel.sortBy,
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final holdings = _viewModel.holdings;
          if (holdings.isEmpty) {
            return EmptyState(
              icon: Icons.pie_chart_outline,
              title: 'No holdings yet',
              message: 'Stocks you buy will appear here with live P&L.',
              action: FilledButton.icon(
                onPressed: () => AppScope.of(context).currentTab.value = HomeTab.market,
                icon: const Icon(Icons.show_chart),
                label: const Text('Browse market'),
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: ListenableBuilder(
                  listenable: _viewModel.valuation,
                  builder: (context, _) => PortfolioSummaryCard(
                    summary: _viewModel.summarize(),
                    holdingsCount: holdings.length,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: ListenableBuilder(
                  listenable: _viewModel.valuation,
                  builder: (context, _) => _AnalyticsEntryCard(holdings: holdings),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _SortBar(sort: _viewModel.sort, onToggle: () => _viewModel.sortBy(_viewModel.sort.field)),
                        const Divider(),
                        Expanded(
                          // A plain children list (<=10 rows) lets keyed rows keep their
                          // state, including flash animations, when the sort reorders them.
                          child: ListView(
                            key: const PageStorageKey('holdings-list'),
                            children: [
                              for (final holding in holdings)
                                HoldingRow(
                                  key: ValueKey(holding.symbol),
                                  holding: holding,
                                  onTap: () => openOrderTicket(context, holding.symbol),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

class _AnalyticsEntryCard extends StatelessWidget {
  const _AnalyticsEntryCard({required this.holdings});

  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);
    final theme = Theme.of(context);

    var winners = 0;
    var losers = 0;
    Holding? best;
    var bestPct = double.negativeInfinity;

    for (final h in holdings) {
      final ltp = deps.quotes.quoteOf(h.symbol).ltp;
      final pnl = h.pnl(ltp);
      if (pnl.isPositive) {
        winners++;
      } else if (pnl.isNegative) {
        losers++;
      }
      final pct = h.pnlPercent(ltp).basisPoints / 100.0;
      if (pct > bestPct) {
        bestPct = pct;
        best = h;
      }
    }

    return Material(
      color: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.cardBorder),
      ),
      child: InkWell(
        onTap: () => openAnalyticsScreen(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.analytics_outlined, size: 19, color: palette.isDark ? palette.accent : colors.up),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Portfolio Analytics',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      best == null
                          ? 'Allocation, Performance & Daily P&L'
                          : '$winners gain · $losers loss · Top ${best.symbol}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.pillBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 3),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.sort, required this.onSelected});

  final HoldingsSort sort;
  final ValueChanged<HoldingsSortField> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<HoldingsSortField>(
      tooltip: 'Sort holdings',
      icon: const Icon(Icons.sort),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final field in HoldingsSortField.values)
          CheckedPopupMenuItem(
            value: field,
            checked: field == sort.field,
            child: Text(field.label),
          ),
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.sort, required this.onToggle});

  final HoldingsSort sort;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    );
    final direction = switch ((sort.field, sort.descending)) {
      (HoldingsSortField.symbol, false) => 'A → Z',
      (HoldingsSortField.symbol, true) => 'Z → A',
      (_, true) => 'high → low',
      (_, false) => 'low → high',
    };
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Row(
          children: [
            Flexible(
              child: Text(
                'SORTED BY ${sort.field.label.toUpperCase()}: $direction',
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              sort.descending ? Icons.arrow_downward : Icons.arrow_upward,
              size: 14,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
