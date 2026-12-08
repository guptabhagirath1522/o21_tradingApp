import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../../core/money/percent.dart';
import '../../market/data/quote_store.dart';
import '../../trading/application/portfolio_controller.dart';
import '../../trading/domain/holding.dart';

enum HoldingsSortField {
  pnl('P&L', defaultDescending: true),
  symbol('Symbol', defaultDescending: false),
  currentValue('Current value', defaultDescending: true);

  const HoldingsSortField(this.label, {required this.defaultDescending});
  final String label;
  final bool defaultDescending;
}

typedef HoldingsSort = ({HoldingsSortField field, bool descending});

typedef PortfolioSummary = ({
  Money invested,
  Money currentValue,
  Money pnl,
  Percent pnlPercent,
});

/// Keeps the holdings list sorted against live prices.
///
/// Listeners are notified only when the *order* of rows changes (or the
/// holdings themselves change), not on every tick: each row repaints its own
/// numbers via its quote subscription. So when a row crosses from loss to
/// gain under P&L sort, the list re-lays out once; otherwise it is untouched.
class HoldingsViewModel extends ChangeNotifier {
  HoldingsViewModel({required this._portfolio, required this._quotes}) {
    _portfolio.addListener(_onPortfolioChanged);
    _bindPrices();
    _resort(force: true);
  }

  static const HoldingsSort defaultSort = (field: HoldingsSortField.pnl, descending: true);

  final PortfolioController _portfolio;
  final QuoteStore _quotes;
  HoldingsSort _sort = defaultSort;
  List<String> _order = const [];
  Set<String> _boundSymbols = const {};
  Listenable? _prices;
  late Listenable _valuation;

  HoldingsSort get sort => _sort;

  /// Holdings in display order.
  List<Holding> get holdings {
    final all = _portfolio.portfolio.holdings;
    return [for (final s in _order) all[s]!];
  }

  /// Fires on any price or portfolio change; drives the summary header.
  Listenable get valuation => _valuation;

  /// Picks a sort field; choosing the active field flips its direction.
  void sortBy(HoldingsSortField field) {
    _sort = field == _sort.field
        ? (field: field, descending: !_sort.descending)
        : (field: field, descending: field.defaultDescending);
    _resort(force: true);
  }

  /// Totals from the same published quotes the rows display, so the header
  /// always equals the sum of the visible rows.
  PortfolioSummary summarize() {
    var invested = Money.zero;
    var current = Money.zero;
    for (final holding in _portfolio.portfolio.holdings.values) {
      invested += holding.invested;
      current += holding.currentValue(_quotes.quoteOf(holding.symbol).ltp);
    }
    final pnl = current - invested;
    return (invested: invested, currentValue: current, pnl: pnl, pnlPercent: Percent.ratio(pnl, invested));
  }

  void _onPortfolioChanged() {
    _bindPrices();
    _resort(force: true);
  }

  void _bindPrices() {
    final symbols = _portfolio.portfolio.holdings.keys.toSet();
    if (_prices != null && setEquals(symbols, _boundSymbols)) return;
    _prices?.removeListener(_onPricesChanged);
    _boundSymbols = symbols;
    _prices = _quotes.listenableFor(symbols)..addListener(_onPricesChanged);
    _valuation = Listenable.merge([_portfolio, _prices]);
  }

  void _onPricesChanged() {
    if (_sort.field != HoldingsSortField.symbol) _resort();
  }

  void _resort({bool force = false}) {
    final holdings = _portfolio.portfolio.holdings.values.toList();
    final keys = {
      for (final h in holdings)
        h.symbol: switch (_sort.field) {
          HoldingsSortField.pnl => h.pnl(_quotes.quoteOf(h.symbol).ltp).paise,
          HoldingsSortField.currentValue => h.currentValue(_quotes.quoteOf(h.symbol).ltp).paise,
          HoldingsSortField.symbol => 0,
        },
    };
    holdings.sort((a, b) {
      var result = _sort.field == HoldingsSortField.symbol
          ? a.symbol.compareTo(b.symbol)
          : keys[a.symbol]!.compareTo(keys[b.symbol]!);
      if (_sort.descending) result = -result;
      // Symbol tie-break keeps equal rows from swapping on every tick.
      return result != 0 ? result : a.symbol.compareTo(b.symbol);
    });
    final next = [for (final h in holdings) h.symbol];
    if (!force && listEquals(next, _order)) return;
    _order = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _portfolio.removeListener(_onPortfolioChanged);
    _prices?.removeListener(_onPricesChanged);
    super.dispose();
  }
}
