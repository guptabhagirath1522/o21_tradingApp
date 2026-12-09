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
    final palette = AppPalette.of(context);
    final pnlColor = colors.forSign(summary.pnl.paise.sign);
    final label = theme.textTheme.labelMedium?.copyWith(color: palette.heroMuted);
    final figure = theme.textTheme.titleMedium!.merge(tabularFigures).copyWith(
          color: palette.heroFg,
          fontWeight: FontWeight.w700,
        );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.heroBg,
        borderRadius: BorderRadius.circular(22),
        border: palette.isDark ? Border.all(color: palette.cardBorder) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Current value', style: label),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  pluralize(holdingsCount, 'holding'),
                  style: theme.textTheme.labelSmall?.copyWith(color: palette.heroFg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            summary.currentValue.format(),
            style: theme.textTheme.headlineSmall!.merge(tabularFigures).copyWith(
                  color: palette.heroFg,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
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
                        style: theme.textTheme.bodySmall!
                            .merge(tabularFigures)
                            .copyWith(color: pnlColor, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
