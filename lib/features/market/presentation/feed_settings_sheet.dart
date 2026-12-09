import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';

Future<void> showFeedSettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const FeedSettingsSheet(),
    );

class FeedSettingsSheet extends StatelessWidget {
  const FeedSettingsSheet({super.key});

  String _rateLabel(double rate) =>
      rate == rate.roundToDouble() ? '${rate.toInt()}/s' : '$rate/s';

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final feed = deps.feed;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          feed,
          deps.quotes.throughput,
          deps.showPerformanceOverlay,
          deps.themeMode,
        ]),
        builder: (context, _) {
          final rate = feed.ticksPerSecondPerStock;
          final total = rate * feed.symbols.length;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Mock market feed',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: const Text('Live prices'),
                  subtitle: Text(
                    feed.isRunning
                        ? 'Streaming ticks'
                        : 'Paused, prices frozen',
                  ),
                  value: feed.isRunning,
                  onChanged: (on) => on ? feed.start() : feed.stop(),
                ),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: const Text('Dark mode'),
                  subtitle: Text(
                    deps.themeMode.value == ThemeMode.dark
                        ? 'Charcoal dark theme'
                        : 'Mint light theme',
                  ),
                  value: deps.themeMode.value == ThemeMode.dark,
                  onChanged: (_) => deps.toggleTheme(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: Text(
                    'Tick rate per stock',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in AppConfig.tickRatePresets)
                        ChoiceChip(
                          label: Text(_rateLabel(preset)),
                          selected: preset == rate,
                          onSelected: (_) =>
                              feed.ticksPerSecondPerStock = preset,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Text(
                    '≈ ${total.round()} ticks/s across ${feed.symbols.length} stocks'
                    '${rate >= 5 ? ' (stress level)' : ''}\n'
                    'Received in the last second: ${deps.quotes.throughput.value}',
                    style: theme.textTheme.bodySmall!
                        .merge(tabularFigures)
                        .copyWith(color: muted),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: const Text('Performance overlay'),
                  subtitle: const Text('Frame timing graphs for spotting jank'),
                  value: deps.showPerformanceOverlay.value,
                  onChanged: (on) => deps.showPerformanceOverlay.value = on,
                ),
                const Divider(),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Icon(
                    Icons.restart_alt,
                    color: MarketColors.of(context).down,
                  ),
                  title: const Text('Reset demo account'),
                  subtitle: const Text(
                    'Restore the starting balance and default watchlists; clear holdings and orders',
                  ),
                  onTap: () => _confirmReset(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final deps = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset demo account?'),
        content: const Text(
          'Your wallet, holdings, order history and watchlists will be reset. This can\'t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    var message = 'Demo account reset';
    try {
      await deps.resetDemoData();
    } on Object catch (error) {
      debugPrint('Reset failed: $error');
      message = 'Reset failed. Please try again.';
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
