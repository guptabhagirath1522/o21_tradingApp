import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Symbols whose price subscriptions rebuilt while [action] ran.
Future<List<String>> rebuiltQuoteCells(Future<void> Function() action) async {
  final rebuilt = <String>[];
  debugOnRebuildDirtyWidget = (element, _) {
    final widget = element.widget;
    if (widget is ValueListenableBuilder<Quote>) rebuilt.add(widget.valueListenable.value.symbol);
  };
  try {
    await action();
  } finally {
    debugOnRebuildDirtyWidget = null;
  }
  return rebuilt;
}
