import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../market/presentation/feed_status_button.dart';
import '../../trading/presentation/order_ticket_screen.dart';
import '../application/holdings_view_model.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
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
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: ListenableBuilder(
                  listenable: _viewModel.valuation,
                  builder: (context, _) => PortfolioSummaryCard(
                    summary: _viewModel.summarize(),
                    holdingsCount: holdings.length,
                  ),
                ),
              ),
              _SortBar(sort: _viewModel.sort, onToggle: () => _viewModel.sortBy(_viewModel.sort.field)),
              const Divider(),
              Expanded(
                // A plain children list (≤10 rows) lets keyed rows keep their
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
          );
        },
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
    final style = theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 0.4);
    final direction = switch ((sort.field, sort.descending)) {
      (HoldingsSortField.symbol, false) => 'A → Z',
      (HoldingsSortField.symbol, true) => 'Z → A',
      (_, true) => 'high → low',
      (_, false) => 'low → high',
    };
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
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