import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../features/market/domain/price_history.dart';

class PriceAreaChart extends StatefulWidget {
  const PriceAreaChart({
    super.key,
    required this.values,
    required this.lineColor,
    this.baseline,
    this.badgeText,
    this.height = 160,
    this.showGrid = true,
    this.xLabels = const [],
    this.yFormatter,
    this.interactive = true,
  });

  final List<double> values;
  final Color lineColor;
  final double? baseline;
  final String? badgeText;
  final double height;
  final bool showGrid;
  final List<String> xLabels;
  final String Function(double value)? yFormatter;
  final bool interactive;

  @override
  State<PriceAreaChart> createState() => _PriceAreaChartState();
}

class _PriceAreaChartState extends State<PriceAreaChart> {
  int? _hoverIndex;

  void _updateHover(Offset localPosition, Size size) {
    if (!widget.interactive || widget.values.length < 2) return;
    final leftPad = widget.yFormatter != null ? 54.0 : 8.0;
    final rightPad = 10.0;
    final usable = math.max(1.0, size.width - leftPad - rightPad);
    final t = ((localPosition.dx - leftPad) / usable).clamp(0.0, 1.0);
    final idx = (t * (widget.values.length - 1)).round();
    if (_hoverIndex != idx) setState(() => _hoverIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final activeIdx = _hoverIndex != null && _hoverIndex! < widget.values.length
        ? _hoverIndex
        : null;
    final activeText = activeIdx != null && widget.yFormatter != null
        ? widget.yFormatter!(widget.values[activeIdx])
        : widget.badgeText;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _updateHover(d.localPosition, constraints.biggest),
          onPanUpdate: (d) =>
              _updateHover(d.localPosition, constraints.biggest),
          onPanEnd: (_) => setState(() => _hoverIndex = null),
          onTapUp: (_) => setState(() => _hoverIndex = null),
          child: CustomPaint(
            painter: _PriceAreaPainter(
              values: widget.values,
              lineColor: widget.lineColor,
              gridColor: palette.chartGrid,
              labelColor: theme.colorScheme.onSurfaceVariant,
              tooltipBg: palette.tooltipBg,
              tooltipFg: palette.tooltipFg,
              baseline: widget.baseline,
              badgeText: activeText,
              highlightIndex: activeIdx,
              showGrid: widget.showGrid,
              xLabels: widget.xLabels,
              yFormatter: widget.yFormatter,
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceAreaPainter extends CustomPainter {
  _PriceAreaPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.tooltipBg,
    required this.tooltipFg,
    required this.baseline,
    required this.badgeText,
    required this.highlightIndex,
    required this.showGrid,
    required this.xLabels,
    required this.yFormatter,
  });

  final List<double> values;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final Color tooltipBg;
  final Color tooltipFg;
  final double? baseline;
  final String? badgeText;
  final int? highlightIndex;
  final bool showGrid;
  final List<String> xLabels;
  final String Function(double)? yFormatter;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final leftPad = yFormatter != null ? 54.0 : 8.0;
    final rightPad = 10.0;
    final topPad = badgeText != null ? 28.0 : 12.0;
    final bottomPad = xLabels.isNotEmpty ? 22.0 : 8.0;
    final chartRect = Rect.fromLTRB(
      leftPad,
      topPad,
      math.max(leftPad + 1, size.width - rightPad),
      math.max(topPad + 1, size.height - bottomPad),
    );

    var minVal = values.reduce(math.min);
    var maxVal = values.reduce(math.max);
    if (baseline != null) {
      minVal = math.min(minVal, baseline!);
      maxVal = math.max(maxVal, baseline!);
    }
    final range = (maxVal - minVal).abs();
    final pad = range < 1e-6
        ? math.max(1.0, maxVal.abs() * 0.01)
        : range * 0.14;
    minVal -= pad;
    maxVal += pad;

    double yFor(double v) {
      final t = (v - minVal) / (maxVal - minVal);
      return chartRect.bottom - t * chartRect.height;
    }

    if (showGrid) {
      final gridPaint = Paint()
        ..color = gridColor
        ..strokeWidth = 1;
      const steps = 4;
      for (var i = 0; i <= steps; i++) {
        final y = chartRect.top + (chartRect.height * i / steps);
        canvas.drawLine(
          Offset(chartRect.left, y),
          Offset(chartRect.right, y),
          gridPaint,
        );
        if (yFormatter != null && (i == 0 || i == 2 || i == steps)) {
          final v = maxVal - (maxVal - minVal) * (i / steps);
          _drawText(
            canvas,
            yFormatter!(v),
            Offset(0, y - 6),
            TextStyle(
              color: labelColor,
              fontSize: 10,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxWidth: leftPad - 6,
            align: TextAlign.right,
          );
        }
      }
    }

    if (baseline != null) {
      final by = yFor(baseline!).clamp(chartRect.top, chartRect.bottom);
      final dashPaint = Paint()
        ..color = labelColor.withValues(alpha: 0.45)
        ..strokeWidth = 1;
      for (var x = chartRect.left; x < chartRect.right; x += 7) {
        canvas.drawLine(
          Offset(x, by),
          Offset(math.min(x + 3.5, chartRect.right), by),
          dashPaint,
        );
      }
    }

    final pts = <Offset>[];
    if (values.length == 1) {
      pts.add(Offset(chartRect.left, yFor(values.first)));
      pts.add(Offset(chartRect.right, yFor(values.first)));
    } else {
      for (var i = 0; i < values.length; i++) {
        final x = chartRect.left + chartRect.width * (i / (values.length - 1));
        pts.add(Offset(x, yFor(values[i])));
      }
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final mid = Offset(
        (pts[i].dx + pts[i + 1].dx) / 2,
        (pts[i].dy + pts[i + 1].dy) / 2,
      );
      linePath.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    linePath.lineTo(pts.last.dx, pts.last.dy);

    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, chartRect.bottom)
      ..lineTo(pts.first.dx, chartRect.bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(chartRect);
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final dotIndex = highlightIndex ?? (pts.length - 1);
    final dotPoint = pts[dotIndex.clamp(0, pts.length - 1)];

    if (highlightIndex != null) {
      canvas.drawLine(
        Offset(dotPoint.dx, chartRect.top),
        Offset(dotPoint.dx, chartRect.bottom),
        Paint()
          ..color = lineColor.withValues(alpha: 0.35)
          ..strokeWidth = 1,
      );
    }

    canvas.drawCircle(dotPoint, 6, Paint()..color = lineColor.withValues(alpha: 0.24));
    canvas.drawCircle(dotPoint, 3.6, Paint()..color = lineColor);
    canvas.drawCircle(dotPoint, 1.5, Paint()..color = Colors.white);

    if (badgeText != null && badgeText!.isNotEmpty) {
      _drawTooltip(canvas, badgeText!, dotPoint, chartRect);
    }

    if (xLabels.isNotEmpty) {
      for (var i = 0; i < xLabels.length; i++) {
        final t = xLabels.length == 1 ? 0.5 : i / (xLabels.length - 1);
        final x = chartRect.left + chartRect.width * t;
        _drawText(
          canvas,
          xLabels[i],
          Offset(x - 24, chartRect.bottom + 5),
          TextStyle(color: labelColor, fontSize: 10),
          maxWidth: 48,
          align: TextAlign.center,
        );
      }
    }
  }

  void _drawTooltip(Canvas canvas, String text, Offset anchor, Rect chartRect) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: tooltipFg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillW = tp.width + 16;
    final pillH = tp.height + 8;
    final double left = (anchor.dx - pillW / 2).clamp(
      chartRect.left,
      math.max(chartRect.left, chartRect.right - pillW),
    );
    final top = math.max(2.0, anchor.dy - pillH - 10);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, pillW, pillH),
      const Radius.circular(12),
    );
    canvas.drawRRect(rrect, Paint()..color = tooltipBg);
    tp.paint(canvas, Offset(left + 8, top + 4));
  }

  @override
  bool shouldRepaint(_PriceAreaPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.badgeText != badgeText ||
      oldDelegate.highlightIndex != highlightIndex ||
      oldDelegate.baseline != baseline;
}

class CandlestickChart extends StatelessWidget {
  const CandlestickChart({super.key, required this.candles, this.height = 175});

  final List<OhlcCandle> candles;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final palette = AppPalette.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _CandlestickPainter(
          candles: candles,
          upColor: colors.up,
          downColor: colors.down,
          gridColor: palette.chartGrid,
          labelColor: muted,
        ),
      ),
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  _CandlestickPainter({
    required this.candles,
    required this.upColor,
    required this.downColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<OhlcCandle> candles;
  final Color upColor;
  final Color downColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;
    const leftPad = 58.0;
    const rightPad = 8.0;
    const topPad = 10.0;
    const bottomPad = 14.0;
    final chartRect = Rect.fromLTRB(
      leftPad,
      topPad,
      math.max(leftPad + 1, size.width - rightPad),
      math.max(topPad + 1, size.height - bottomPad),
    );

    var minPaise = candles.first.low.paise;
    var maxPaise = candles.first.high.paise;
    for (final c in candles) {
      if (c.low.paise < minPaise) minPaise = c.low.paise;
      if (c.high.paise > maxPaise) maxPaise = c.high.paise;
    }
    final range = math.max(100, maxPaise - minPaise);
    final pad = (range * 0.12).round();
    minPaise -= pad;
    maxPaise += pad;

    double yFor(int paise) {
      final t = (paise - minPaise) / (maxPaise - minPaise);
      return chartRect.bottom - t * chartRect.height;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const gridRows = 4;
    for (var i = 0; i <= gridRows; i++) {
      final y = chartRect.top + chartRect.height * i / gridRows;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
      final val = (maxPaise - (maxPaise - minPaise) * i / gridRows) / 100.0;
      _drawText(
        canvas,
        '₹${val.toStringAsFixed(0)}',
        Offset(0, y - 6),
        TextStyle(
          color: labelColor,
          fontSize: 10,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        maxWidth: leftPad - 8,
        align: TextAlign.right,
      );
    }

    final slotW = chartRect.width / candles.length;
    final bodyW = (slotW * 0.56).clamp(3.0, 12.0);
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final cx = chartRect.left + slotW * (i + 0.5);
      final color = c.isBullish ? upColor : downColor;

      final wickTop = yFor(c.high.paise);
      final wickBottom = yFor(c.low.paise);
      canvas.drawLine(
        Offset(cx, wickTop),
        Offset(cx, wickBottom),
        Paint()
          ..color = color
          ..strokeWidth = 1.4,
      );

      final openY = yFor(c.open.paise);
      final closeY = yFor(c.close.paise);
      final top = math.min(openY, closeY);
      final bottom = math.max(openY, closeY);
      final bodyRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          cx - bodyW / 2,
          top,
          cx + bodyW / 2,
          math.max(top + 2.0, bottom),
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(bodyRect, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_CandlestickPainter oldDelegate) =>
      oldDelegate.candles != candles ||
      oldDelegate.upColor != upColor ||
      oldDelegate.downColor != downColor ||
      oldDelegate.gridColor != gridColor;
}

typedef BarDatum = ({String label, double value, String valueLabel});

class DivergingBarChart extends StatelessWidget {
  const DivergingBarChart({super.key, required this.bars, this.height = 200});

  final List<BarDatum> bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final palette = AppPalette.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minWidth = bars.length * 66.0;
          final width = math.max(constraints.maxWidth, minWidth);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              height: height,
              child: CustomPaint(
                painter: _DivergingBarPainter(
                  bars: bars,
                  upColor: colors.up,
                  downColor: colors.down,
                  gridColor: palette.chartGrid,
                  labelColor: muted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DivergingBarPainter extends CustomPainter {
  _DivergingBarPainter({
    required this.bars,
    required this.upColor,
    required this.downColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<BarDatum> bars;
  final Color upColor;
  final Color downColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    const topPad = 20.0;
    const bottomPad = 36.0;
    const sidePad = 8.0;
    final chartRect = Rect.fromLTRB(
      sidePad,
      topPad,
      math.max(sidePad + 1, size.width - sidePad),
      math.max(topPad + 1, size.height - bottomPad),
    );

    final maxPos = bars.fold<double>(
      0,
      (m, b) => math.max(m, b.value > 0 ? b.value : 0),
    );
    final maxNeg = bars.fold<double>(
      0,
      (m, b) => math.max(m, b.value < 0 ? -b.value : 0),
    );
    final totalSpan = math.max(1.0, maxPos + maxNeg);
    final zeroY = maxPos == 0 && maxNeg == 0
        ? chartRect.center.dy
        : chartRect.top + chartRect.height * (maxPos / totalSpan);

    canvas.drawLine(
      Offset(chartRect.left, zeroY),
      Offset(chartRect.right, zeroY),
      Paint()
        ..color = gridColor
        ..strokeWidth = 1.4,
    );

    final slotW = chartRect.width / bars.length;
    final barW = (slotW * 0.56).clamp(12.0, 40.0);

    for (var i = 0; i < bars.length; i++) {
      final b = bars[i];
      final cx = chartRect.left + slotW * (i + 0.5);
      final positive = b.value >= 0;
      final color = positive ? upColor : downColor;
      final barHeight = totalSpan == 0
          ? 0.0
          : (b.value.abs() / totalSpan) * chartRect.height;

      final rect = positive
          ? Rect.fromLTRB(
              cx - barW / 2,
              math.max(chartRect.top, zeroY - barHeight),
              cx + barW / 2,
              zeroY,
            )
          : Rect.fromLTRB(
              cx - barW / 2,
              zeroY,
              cx + barW / 2,
              math.min(chartRect.bottom, zeroY + barHeight),
            );

      final rrect = RRect.fromRectAndCorners(
        rect.height < 2
            ? Rect.fromLTWH(
                rect.left,
                positive ? zeroY - 2 : zeroY,
                rect.width,
                2,
              )
            : rect,
        topLeft: positive ? const Radius.circular(6) : Radius.zero,
        topRight: positive ? const Radius.circular(6) : Radius.zero,
        bottomLeft: positive ? Radius.zero : const Radius.circular(6),
        bottomRight: positive ? Radius.zero : const Radius.circular(6),
      );
      canvas.drawRRect(rrect, Paint()..color = color);

      final labelY = positive
          ? math.max(0.0, rect.top - 15)
          : math.min(chartRect.bottom + 2, rect.bottom + 3);
      _drawText(
        canvas,
        b.valueLabel,
        Offset(cx - slotW / 2, labelY),
        TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        maxWidth: slotW,
        align: TextAlign.center,
      );

      _drawText(
        canvas,
        b.label,
        Offset(cx - slotW / 2, size.height - 16),
        TextStyle(color: labelColor, fontSize: 10, fontWeight: FontWeight.w600),
        maxWidth: slotW,
        align: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_DivergingBarPainter oldDelegate) =>
      oldDelegate.bars != bars ||
      oldDelegate.upColor != upColor ||
      oldDelegate.downColor != downColor ||
      oldDelegate.gridColor != gridColor;
}

typedef DonutSlice = ({String label, double value, Color color});

class AllocationDonutChart extends StatelessWidget {
  const AllocationDonutChart({
    super.key,
    required this.slices,
    required this.centerTitle,
    required this.centerValue,
    this.size = 156,
  });

  final List<DonutSlice> slices;
  final String centerTitle;
  final String centerValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(
              slices: slices,
              trackColor: palette.chartGrid,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerTitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                centerValue,
                style: theme.textTheme.titleMedium!
                    .merge(tabularFigures)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.trackColor});

  final List<DonutSlice> slices;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: math.min(size.width, size.height) / 2 - stroke / 2,
    );
    final total = slices.fold<double>(
      0,
      (s, item) => s + math.max(0, item.value),
    );
    if (total <= 0) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }

    final gap = slices.where((s) => s.value > 0).length > 1 ? 0.045 : 0.0;
    var startAngle = -math.pi / 2;
    for (final s in slices) {
      if (s.value <= 0) continue;
      final sweep = (s.value / total) * math.pi * 2;
      final drawSweep = math.max(0.02, sweep - gap);
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        drawSweep,
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.slices != slices || oldDelegate.trackColor != trackColor;
}

void _drawText(
  Canvas canvas,
  String text,
  Offset offset,
  TextStyle style, {
  required double maxWidth,
  TextAlign align = TextAlign.left,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: align,
    maxLines: 1,
    ellipsis: '…',
    textDirection: TextDirection.ltr,
  )..layout(minWidth: maxWidth, maxWidth: maxWidth);
  tp.paint(canvas, offset);
}
