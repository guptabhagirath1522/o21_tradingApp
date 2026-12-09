import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/fitted_text.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../market/presentation/feed_status_button.dart';
import '../domain/order.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).portfolio;
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final colors = MarketColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 6),
          FeedStatusButton(),
          SizedBox(width: 12),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final portfolio = controller.portfolio;
          final realized = portfolio.orders.fold<Money>(
            Money.zero,
            (sum, o) => sum + (o.realizedPnl ?? Money.zero),
          );
          final hasRealized = portfolio.orders.any((o) => o.realizedPnl != null);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: palette.heroBg,
                    borderRadius: BorderRadius.circular(22),
                    border: palette.isDark ? Border.all(color: palette.cardBorder) : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.account_balance_wallet_outlined, color: palette.accent),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Available balance',
                              style: theme.textTheme.labelMedium?.copyWith(color: palette.heroMuted),
                            ),
                            const SizedBox(height: 2),
                            FittedText(
                              portfolio.balance.format(),
                              alignment: Alignment.centerLeft,
                              style: theme.textTheme.titleLarge!
                                  .merge(tabularFigures)
                                  .copyWith(color: palette.heroFg, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              pluralize(portfolio.orders.length, 'order'),
                              style: theme.textTheme.labelSmall?.copyWith(color: palette.heroFg),
                            ),
                          ),
                          if (hasRealized) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Realised ${realized.format(signed: true)}',
                              style: theme.textTheme.labelSmall!.merge(tabularFigures).copyWith(
                                    color: colors.forSign(realized.paise.sign),
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: portfolio.orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders yet',
                        message: 'Orders you place from the Market, a watchlist or Holdings will appear here.',
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: palette.cardBg,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            key: const PageStorageKey('orders-list'),
                            itemCount: portfolio.orders.length,
                            separatorBuilder: (_, _) => const Divider(indent: 68),
                            itemBuilder: (context, index) {
                              final order = portfolio.orders[index];
                              return _OrderRow(key: ValueKey(order.id), order: order);
                            },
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

class _OrderRow extends StatelessWidget {
  const _OrderRow({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final muted = theme.colorScheme.onSurfaceVariant;
    final numbers = theme.textTheme.bodySmall!.merge(tabularFigures);
    final pnl = order.realizedPnl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          StockAvatar(symbol: order.symbol, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(order.symbol, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: sideColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.side.label.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: sideColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(formatDateTime(order.placedAt), style: numbers.copyWith(color: muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedText(
                  '${order.quantity} × ${order.price.format()}',
                  style: theme.textTheme.bodyMedium!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                FittedText(
                  pnl == null ? order.value.format() : '${order.value.format()} · P&L ${pnl.format(signed: true)}',
                  style: numbers.copyWith(color: pnl == null ? muted : colors.forSign(pnl.paise.sign)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
