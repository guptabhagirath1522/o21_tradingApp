import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import 'feed_settings_sheet.dart';

/// App-bar chip showing whether the mock feed is live and how fast it runs.
/// Tapping it opens the feed settings.
class FeedStatusButton extends StatelessWidget {
  const FeedStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final colors = MarketColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([deps.feed, deps.quotes.throughput]),
      builder: (context, _) {
        final running = deps.feed.isRunning;
        return ActionChip(
          tooltip: 'Feed settings',
          avatar: Icon(Icons.circle, size: 10, color: running ? colors.up : colors.muted),
          label: Text(
            running ? '${deps.quotes.throughput.value} ticks/s' : 'Paused',
            style: tabularFigures,
          ),
          onPressed: () => showFeedSettings(context),
        );
      },
    );
  }
}
