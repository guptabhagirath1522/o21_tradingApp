import 'package:material_ui/material_ui.dart';

import '../features/holdings/presentation/holdings_screen.dart';
import '../features/market/presentation/market_screen.dart';
import '../features/trading/presentation/orders_screen.dart';
import '../features/watchlist/presentation/watchlist_screen.dart';
import 'app_dependencies.dart';
import 'app_scope.dart';

/// Bottom-navigation shell.
///
/// Only the visible tab is built. Inactive tabs hold no price subscriptions,
/// and on return they read the store's current quotes, so nothing is stale.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    final warning = AppScope.of(context).storageWarning;
    if (warning != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(warning)));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = AppScope.of(context).currentTab;
    return ValueListenableBuilder<HomeTab>(
      valueListenable: currentTab,
      builder: (context, tab, _) => Scaffold(
        body: switch (tab) {
          HomeTab.market => const MarketScreen(),
          HomeTab.watchlists => const WatchlistScreen(),
          HomeTab.holdings => const HoldingsScreen(),
          HomeTab.orders => const OrdersScreen(),
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          onDestinationSelected: (index) => currentTab.value = HomeTab.values[index],
          destinations: const [
            NavigationDestination(icon: Icon(Icons.show_chart), label: 'Market'),
            NavigationDestination(icon: Icon(Icons.bookmarks_outlined), selectedIcon: Icon(Icons.bookmarks), label: 'Watchlists'),
            NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'Holdings'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
          ],
        ),
      ),
    );
  }
}
