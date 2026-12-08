import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/fitted_text.dart';
import '../../market/presentation/feed_status_button.dart';
import '../domain/order.dart';

/// Executed order history, newest first, with the wallet balance on top.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).portfolio;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: const [FeedStatusButton(), SizedBox(width: 8)],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final portfolio = controller.portfolio;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Available balance'),
                    trailing: Text(
                      portfolio.balance.format(),
                      style: theme.textTheme.titleMedium!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w600),
                    ),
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
                    : ListView.separated(
                        key: const PageStorageKey('orders-list'),
                        itemCount: portfolio.orders.length,
                        separatorBuilder: (_, _) => const Divider(indent: 16),
                        itemBuilder: (context, index) {
                          final order = portfolio.orders[index];
                          return _OrderRow(key: ValueKey(order.id), order: order);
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: sideColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              order.side.label.toUpperCase(),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(color: sideColor, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.symbol, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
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
                  style: theme.textTheme.bodyMedium!.merge(tabularFigures),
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
