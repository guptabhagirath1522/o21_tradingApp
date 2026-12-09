import 'package:material_ui/material_ui.dart';

import '../features/holdings/presentation/holdings_screen.dart';
import '../features/market/presentation/market_screen.dart';
import '../features/trading/presentation/orders_screen.dart';
import '../features/watchlist/presentation/watchlist_screen.dart';
import 'app_dependencies.dart';
import 'app_scope.dart';
import 'theme.dart';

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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(warning)));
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
        bottomNavigationBar: _FloatingPillNavBar(
          key: const Key('bottom-nav'),
          selected: tab,
          onSelected: (next) => currentTab.value = next,
        ),
      ),
    );
  }
}

class _FloatingPillNavBar extends StatelessWidget {
  const _FloatingPillNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  static const _items = [
    (
      tab: HomeTab.market,
      label: 'Market',
      icon: Icons.show_chart_rounded,
      activeIcon: Icons.show_chart_rounded,
    ),
    (
      tab: HomeTab.watchlists,
      label: 'Watchlists',
      icon: Icons.bookmarks_outlined,
      activeIcon: Icons.bookmarks_rounded,
    ),
    (
      tab: HomeTab.holdings,
      label: 'Holdings',
      icon: Icons.pie_chart_outline_rounded,
      activeIcon: Icons.pie_chart_rounded,
    ),
    (
      tab: HomeTab.orders,
      label: 'Orders',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          height: 62,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: palette.navBg,
            borderRadius: BorderRadius.circular(32),
            border: palette.isDark
                ? Border.all(color: palette.cardBorder)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: palette.isDark ? 0.45 : 0.16,
                ),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (final item in _items)
                Expanded(
                  child: _NavPillItem(
                    label: item.label,
                    icon: item.tab == selected ? item.activeIcon : item.icon,
                    selected: item.tab == selected,
                    onTap: () => onSelected(item.tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final fg = selected ? palette.onAccent : palette.navInactive;
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        selected: selected,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              height: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: selected ? palette.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(26),
              ),
              child: selected
                  ? Center(child: Icon(icon, size: 22, color: fg))
                  : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          color: fg,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ],
                ),
            ),
          ),
        ),
      ),
    );
  }
}
