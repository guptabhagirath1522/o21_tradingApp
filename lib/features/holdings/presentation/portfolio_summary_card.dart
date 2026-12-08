import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/fitted_text.dart';
import '../application/holdings_view_model.dart';

class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key, required this.summary, required this.holdingsCount});

  final PortfolioSummary summary;
  final int holdingsCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final pnlColor = colors.forSign(summary.pnl.paise.sign);
    final label = theme.textTheme.labelMedium?.copyWith(color: muted);
    final figure = theme.textTheme.titleMedium!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w600);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Current value', style: label),
                const Spacer(),
                Text(pluralize(holdingsCount, 'holding'), style: label),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              summary.currentValue.format(),
              style: theme.textTheme.headlineSmall!.merge(tabularFigures).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Invested', style: label),
                      const SizedBox(height: 2),
                      FittedText(summary.invested.format(), style: figure, alignment: Alignment.centerLeft),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Total P&L', style: label),
                      const SizedBox(height: 2),
                      FittedText(summary.pnl.format(signed: true), style: figure.copyWith(color: pnlColor)),
                      Text(
                        summary.pnlPercent.format(),
                        style: theme.textTheme.bodySmall!.merge(tabularFigures).copyWith(color: pnlColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
