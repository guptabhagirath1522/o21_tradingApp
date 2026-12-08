import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/label_value_row.dart';
import '../domain/order.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final pnl = order.realizedPnl;

    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: sideColor.withValues(alpha: 0.15),
                child: Icon(Icons.check_rounded, size: 44, color: sideColor),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${order.side.label} order executed',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${pluralize(order.quantity, 'share')} of ${order.symbol} at ${order.price.format()}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  children: [
                    LabelValueRow.text(label: 'Side', value: order.side.label, valueColor: sideColor),
                    LabelValueRow.text(label: 'Quantity', value: '${order.quantity}'),
                    LabelValueRow.text(label: 'Fill price', value: order.price.format()),
                    LabelValueRow.text(label: 'Order value', value: order.value.format(), emphasize: true),
                    if (pnl != null)
                      LabelValueRow.text(
                        label: 'Realised P&L',
                        value: pnl.format(signed: true),
                        valueColor: colors.forSign(pnl.paise.sign),
                      ),
                    const Divider(height: 16),
                    ListenableBuilder(
                      listenable: deps.portfolio,
                      builder: (context, _) => LabelValueRow.text(
                        label: 'Wallet balance',
                        value: deps.portfolio.portfolio.balance.format(),
                      ),
                    ),
                    LabelValueRow.text(label: 'Order ID', value: order.id),
                    LabelValueRow.text(label: 'Time', value: formatDateTime(order.placedAt)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.pie_chart_outline),
              label: const Text('View holdings'),
              onPressed: () {
                deps.currentTab.value = HomeTab.holdings;
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
