import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../features/market/domain/quote.dart';






class QuoteBuilder extends StatelessWidget {
  const QuoteBuilder({super.key, required this.symbol, required this.builder});

  final String symbol;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Quote>(
      valueListenable: AppScope.of(context).quotes.listenable(symbol),
      builder: (context, quote, _) => builder(context, quote),
    );
  }
}
