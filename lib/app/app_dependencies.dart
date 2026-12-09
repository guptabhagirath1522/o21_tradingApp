import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/persistence/key_value_store.dart';
import '../features/market/data/mock_market_feed.dart';
import '../features/market/data/quote_store.dart';
import '../features/market/domain/market_feed.dart';
import '../features/trading/application/portfolio_controller.dart';
import '../features/trading/data/portfolio_repository.dart';
import '../features/watchlist/application/watchlist_controller.dart';
import '../features/watchlist/data/watchlist_repository.dart';

enum HomeTab { market, watchlists, holdings, orders }


class AppDependencies {
  AppDependencies({
    required this.feed,
    required this.quotes,
    required this.portfolio,
    required this.watchlists,
    this.storageWarning,
  });

  
  
  static Future<AppDependencies> create() async {
    KeyValueStore storage;
    String? warning;
    try {
      storage = SharedPreferencesStore(await SharedPreferences.getInstance());
    } on Object catch (error) {
      debugPrint('Persistent storage unavailable: $error');
      storage = InMemoryStore();
      warning = 'Storage is unavailable. Changes will not be saved this session.';
    }

    final feed = MockMarketFeed()..start();
    return forStorage(storage, feed: feed, storageWarning: warning);
  }

  static AppDependencies forStorage(
    KeyValueStore storage, {
    required MarketFeed feed,
    QuoteStore? quotes,
    String? storageWarning,
  }) {
    final quoteStore = quotes ?? QuoteStore(feed: feed);
    return AppDependencies(
      feed: feed,
      quotes: quoteStore,
      portfolio: PortfolioController(repository: PortfolioRepository(storage), quotes: quoteStore),
      watchlists: WatchlistController(repository: WatchlistRepository(storage)),
      storageWarning: storageWarning,
    );
  }

  final MarketFeed feed;
  final QuoteStore quotes;
  final PortfolioController portfolio;
  final WatchlistController watchlists;
  final String? storageWarning;

  final ValueNotifier<HomeTab> currentTab = ValueNotifier(HomeTab.market);
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier(false);
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);

  void toggleTheme() {
    themeMode.value = themeMode.value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }

  
  Future<void> resetDemoData() async {
    await portfolio.reset();
    await watchlists.reset();
  }

  void dispose() {
    currentTab.dispose();
    showPerformanceOverlay.dispose();
    themeMode.dispose();
    portfolio.dispose();
    watchlists.dispose();
    quotes.dispose();
    feed.dispose();
  }
}
