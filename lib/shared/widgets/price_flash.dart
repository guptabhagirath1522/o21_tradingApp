import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../features/market/domain/quote.dart';





class PriceFlash extends StatefulWidget {
  const PriceFlash({
    super.key,
    required this.quote,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  final Quote quote;
  final Widget child;
  final EdgeInsetsGeometry padding;

  static const Duration duration = Duration(milliseconds: 650);

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PriceFlash.duration,
    value: 0,
  );
  PriceDirection _direction = PriceDirection.unchanged;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    final quote = widget.quote;
    final isNewTick = quote.symbol == oldWidget.quote.symbol && quote.sequence != oldWidget.quote.sequence;
    if (isNewTick && quote.direction != PriceDirection.unchanged) {
      _direction = quote.direction;
      _controller.reverse(from: 1);
    } else if (quote.symbol != oldWidget.quote.symbol) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final base = _direction == PriceDirection.up ? colors.up : colors.down;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: base.withValues(alpha: 0.32 * Curves.easeIn.transform(_controller.value)),
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: child,
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );
  }
}
