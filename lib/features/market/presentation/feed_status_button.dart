import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../app/theme.dart';
import 'feed_settings_sheet.dart';

class FeedStatusButton extends StatelessWidget {
  const FeedStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final colors = MarketColors.of(context);
    final palette = AppPalette.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([deps.feed, deps.quotes.throughput]),
      builder: (context, _) {
        final running = deps.feed.isRunning;
        return ActionChip(
          tooltip: 'Feed settings',
          backgroundColor: palette.cardBg,
          side: BorderSide(color: palette.cardBorder),
          shape: const StadiumBorder(),
          avatar: Icon(Icons.circle, size: 9, color: running ? colors.up : colors.muted),
          label: Text(
            running ? '${deps.quotes.throughput.value} ticks/s' : 'Paused',
            style: tabularFigures.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          onPressed: () => showFeedSettings(context),
        );
      },
    );
  }
}
