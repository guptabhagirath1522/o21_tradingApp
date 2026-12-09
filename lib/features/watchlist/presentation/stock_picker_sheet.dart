import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/quote_builder.dart';
import '../../../shared/widgets/stock_avatar.dart';
import '../../market/domain/stock.dart';



Future<Set<String>?> showStockPicker(
  BuildContext context, {
  required String watchlistName,
  required Iterable<String> initiallySelected,
}) =>
    showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _StockPickerSheet(
        watchlistName: watchlistName,
        initiallySelected: initiallySelected.toSet(),
      ),
    );

class _StockPickerSheet extends StatefulWidget {
  const _StockPickerSheet({required this.watchlistName, required this.initiallySelected});

  final String watchlistName;
  final Set<String> initiallySelected;

  @override
  State<_StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<_StockPickerSheet> {
  late final Set<String> _selected = {...widget.initiallySelected};

  void _toggle(String symbol) => setState(() {
        if (!_selected.remove(symbol)) _selected.add(symbol);
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Stocks in ${widget.watchlistName}', style: theme.textTheme.titleLarge),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: StockUniverse.all.length,
                itemBuilder: (context, index) {
                  final stock = StockUniverse.all[index];
                  final checked = _selected.contains(stock.symbol);
                  return CheckboxListTile(
                    key: ValueKey(stock.symbol),
                    value: checked,
                    onChanged: (_) => _toggle(stock.symbol),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Row(
                      children: [
                        StockAvatar(symbol: stock.symbol, size: 30),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              Text(
                                stock.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    secondary: QuoteBuilder(
                      symbol: stock.symbol,
                      builder: (context, quote) => Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(quote.ltp.format(), style: tabularFigures),
                          Text(
                            quote.changePercent.format(),
                            style: theme.textTheme.bodySmall!
                                .merge(tabularFigures)
                                .copyWith(color: colors.forSign(quote.change.paise.sign)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _selected),
                child: Text('Save (${_selected.length} selected)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
