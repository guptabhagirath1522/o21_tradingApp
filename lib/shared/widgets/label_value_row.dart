import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A "label ........ value" line used in summaries and receipts.
class LabelValueRow extends StatelessWidget {
  const LabelValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasize = false,
  });

  final String label;
  final Widget value;
  final Color? valueColor;
  final bool emphasize;

  /// Convenience for plain-text values.
  LabelValueRow.text({
    super.key,
    required this.label,
    required String value,
    this.valueColor,
    this.emphasize = false,
  }) : value = Text(value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle = (emphasize ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)!
        .merge(tabularFigures)
        .copyWith(color: valueColor, fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          DefaultTextStyle.merge(style: valueStyle, textAlign: TextAlign.end, child: value),
        ],
      ),
    );
  }
}
