import 'package:material_ui/material_ui.dart';

import '../../../app/app_dependencies.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/label_value_row.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../domain/order.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final palette = AppPalette.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.up : colors.down;
    final pnl = order.realizedPnl;

    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.heroBg,
                borderRadius: BorderRadius.circular(24),
                border: palette.isDark ? Border.all(color: palette.cardBorder) : null,
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: sideColor.withValues(alpha: 0.2),
                    child: Icon(Icons.check_rounded, size: 40, color: sideColor),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${order.side.label} order executed',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: palette.heroFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StockAvatar(symbol: order.symbol, size: 24),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${pluralize(order.quantity, 'share')} of ${order.symbol} at ${order.price.format()}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: palette.heroMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.cardBorder),
              ),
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
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                ),
                icon: const Icon(Icons.pie_chart_outline),
                label: const Text('View holdings', style: TextStyle(fontWeight: FontWeight.w700)),
                onPressed: () {
                  deps.currentTab.value = HomeTab.holdings;
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
