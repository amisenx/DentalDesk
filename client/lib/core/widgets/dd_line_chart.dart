import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import '../utils/fa.dart';
import '../utils/jalali.dart';
import 'dd_widgets.dart';

/// One month of a dashboard chart.
class DDLineChartPoint {
  const DDLineChartPoint({
    required this.jalaliYear,
    required this.jalaliMonth,
    required this.value,
  });

  final int jalaliYear;
  final int jalaliMonth;
  final num value;

  String get monthName => jalaliMonths[jalaliMonth - 1];

  /// «خرداد ۱۴۰۴»
  String get title => '$monthName ${faDigits('$jalaliYear')}';
}

/// How a monthly series is drawn.
///
/// Counts (new patients) use [column]: each month is a separate
/// quantity, and bars compare them. Money uses [area]: the shape of
/// the twelve months is a trend, not twelve unrelated totals.
enum DDChartVariant { area, column }

/// A monthly chart in the apricot palette, built for RTL reading: the
/// oldest month sits on the right, the current month on the left.
///
/// Hovering a month shows the exact value. When every month is zero
/// the chart degrades to a quiet empty state.
class DDLineChart extends StatefulWidget {
  const DDLineChart({
    super.key,
    required this.points,
    required this.unit,
    this.money = false,
    this.chartHeight = 168,
    this.variant = DDChartVariant.area,
    this.color,
    this.seriesLabel,
  });

  /// Months from oldest to newest. The last point is the current month.
  final List<DDLineChartPoint> points;

  /// Persian unit of the measured value («بیمار» / «تومان»).
  final String unit;

  /// Whether values are money (tooltip uses the money formatter).
  final bool money;

  final double chartHeight;
  final DDChartVariant variant;

  /// Series color. Defaults to apricot. Pass [DDColors.accent] for counts.
  final Color? color;

  /// Short name drawn in the legend, next to the current-month key.
  final String? seriesLabel;

  bool get _isEmpty => points.every((p) => p.value <= 0);

  @override
  State<DDLineChart> createState() => _DDLineChartState();
}

class _DDLineChartState extends State<DDLineChart> {
  int? _hover;

  Color get _color => widget.color ?? DDColors.primary;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty || widget._isEmpty) {
      return SizedBox(
        height: widget.chartHeight,
        child: const Center(
          child: Text(
            S.emptyChart,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: DDColors.textMuted,
            ),
          ),
        ),
      );
    }

    final maxValue = _niceCeil(_maxOf(widget.points));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.seriesLabel != null) ...[
          _Legend(color: _color, label: widget.seriesLabel!),
          const SizedBox(height: 8),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final plotWidth = math.max(0.0, constraints.maxWidth - _axisWidth);
            return Column(
              children: [
                SizedBox(
                  height: widget.chartHeight,
                  child: Row(
                    textDirection: TextDirection.ltr,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: _axisWidth,
                        child: _YAxis(
                          maxValue: maxValue,
                          height: widget.chartHeight,
                          money: widget.money,
                        ),
                      ),
                      Expanded(
                        child: _Plot(
                          points: widget.points,
                          maxValue: maxValue,
                          color: _color,
                          variant: widget.variant,
                          hover: _hover,
                          plotWidth: plotWidth,
                          money: widget.money,
                          unit: widget.unit,
                          onHover: (i) {
                            if (i == _hover) return;
                            setState(() => _hover = i);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: _axisWidth),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.points.length; i++)
                          Expanded(
                            child: Text(
                              widget.points[i].monthName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: i == widget.points.length - 1
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == widget.points.length - 1
                                    ? _color
                                    : DDColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Title, one-line reading hint, and the chart. Same frame on every screen.
class DDChartFrame extends StatelessWidget {
  const DDChartFrame({
    super.key,
    required this.title,
    this.hint,
    required this.chart,
  });

  final String title;
  final String? hint;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              style: const TextStyle(fontSize: 12, color: DDColors.textMuted),
            ),
          ],
          const SizedBox(height: 12),
          chart,
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _swatch(color, filled: true),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: DDColors.textMuted,
          ),
        ),
        const SizedBox(width: 14),
        _swatch(color, filled: false),
        const SizedBox(width: 6),
        Text(
          S.currentMonthMark,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _swatch(Color color, {required bool filled}) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.55) : color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _YAxis extends StatelessWidget {
  const _YAxis({
    required this.maxValue,
    required this.height,
    required this.money,
  });

  final double maxValue;
  final double height;
  final bool money;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (final tick in const [1.0, 0.5, 0.0])
          Positioned(
            top: _chartY(maxValue * tick, maxValue, height) - 7,
            left: 0,
            right: 8,
            child: Text(
              _axisLabel(maxValue * tick, money),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: DDColors.textMuted,
                height: 1,
              ),
            ),
          ),
      ],
    );
  }
}

class _Plot extends StatelessWidget {
  const _Plot({
    required this.points,
    required this.maxValue,
    required this.color,
    required this.variant,
    required this.hover,
    required this.plotWidth,
    required this.money,
    required this.unit,
    required this.onHover,
  });

  final List<DDLineChartPoint> points;
  final double maxValue;
  final Color color;
  final DDChartVariant variant;
  final int? hover;
  final double plotWidth;
  final bool money;
  final String unit;
  final ValueChanged<int?> onHover;

  @override
  Widget build(BuildContext context) {
    final n = points.length;
    return MouseRegion(
      onHover: (event) {
        if (n == 0 || plotWidth <= 0) return;
        final col = plotWidth / n;
        final fromRight = plotWidth - event.localPosition.dx;
        final index = (fromRight / col).floor().clamp(0, n - 1);
        onHover(index);
      },
      onExit: (_) => onHover(null),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ChartPainter(
                points: points,
                maxValue: maxValue,
                color: color,
                variant: variant,
                hover: hover,
              ),
            ),
          ),
          if (hover != null) _tooltip(hover!),
        ],
      ),
    );
  }

  Widget _tooltip(int index) {
    final point = points[index];
    final value = money
        ? faMoney(point.value)
        : '${faDigits('${point.value}')} $unit';
    final col = plotWidth / points.length;
    final center = plotWidth - (index + 0.5) * col;
    const tipWidth = 156.0;
    final left = (center - tipWidth / 2)
        .clamp(0.0, math.max(0.0, plotWidth - tipWidth))
        .toDouble();
    return Positioned(
      left: left,
      top: 4,
      width: tipWidth,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: DDColors.text,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  point.title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const double _axisWidth = 52;
const double _topPad = 28;
const double _bottomPad = 8;

double _chartY(double value, double max, double height) {
  final plotH = height - _topPad - _bottomPad;
  final t = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
  return _topPad + (1 - t) * plotH;
}

double _maxOf(List<DDLineChartPoint> points) {
  num max = 0;
  for (final p in points) {
    if (p.value > max) max = p.value;
  }
  return max <= 0 ? 1 : max.toDouble();
}

/// Ceil to a 1/2/5 × 10ⁿ tick so the axis ends on a readable number.
double _niceCeil(num raw) {
  final value = raw.toDouble();
  if (value <= 0) return 1;
  final exp = math.pow(10, (math.log(value) / math.ln10).floor()).toDouble();
  final fraction = value / exp;
  final niceFraction = fraction <= 1
      ? 1.0
      : fraction <= 2
      ? 2.0
      : fraction <= 5
      ? 5.0
      : 10.0;
  return niceFraction * exp;
}

String _axisLabel(double value, bool money) {
  if (value.abs() < 0.001) return faDigits('0');
  if (money || value >= 10000) return faCompact(value);
  if ((value - value.roundToDouble()).abs() < 0.01) {
    return faDigit(value.round());
  }
  return faDigits(value.toStringAsFixed(1));
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.points,
    required this.maxValue,
    required this.color,
    required this.variant,
    required this.hover,
  });

  final List<DDLineChartPoint> points;
  final double maxValue;
  final Color color;
  final DDChartVariant variant;
  final int? hover;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = _chartY(0, maxValue, size.height);
    final column = size.width / points.length;

    final grid = Paint()
      ..color = DDColors.border
      ..strokeWidth = 1;
    for (final tick in const [1.0, 0.5, 0.0]) {
      final y = _chartY(maxValue * tick, maxValue, size.height);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    Offset centerOf(int i) {
      final x = size.width - (i + 0.5) * column;
      final y = _chartY(points[i].value.toDouble(), maxValue, size.height);
      return Offset(x, y);
    }

    if (hover != null && hover! >= 0 && hover! < points.length) {
      final x = size.width - (hover! + 0.5) * column;
      final rect = Rect.fromCenter(
        center: Offset(x, size.height / 2),
        width: column,
        height: size.height,
      );
      canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.07));
    }

    if (variant == DDChartVariant.column) {
      _paintColumns(canvas, size, baseline, column);
    } else {
      _paintArea(canvas, size, baseline, centerOf);
    }
  }

  void _paintColumns(Canvas canvas, Size size, double baseline, double column) {
    final barWidth = math.min(18.0, column * 0.46);
    for (var i = 0; i < points.length; i++) {
      final x = size.width - (i + 0.5) * column;
      final y = _chartY(points[i].value.toDouble(), maxValue, size.height);
      final current = i == points.length - 1;
      final hot = i == hover || current;
      final paint = Paint()
        ..color = points[i].value <= 0
            ? DDColors.border
            : color.withValues(alpha: hot ? 1 : 0.45);
      if (points[i].value <= 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(x, baseline - 1),
              width: barWidth,
              height: 2,
            ),
            const Radius.circular(1),
          ),
          paint,
        );
        continue;
      }
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(x - barWidth / 2, y, x + barWidth / 2, baseline),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        paint,
      );
    }
  }

  void _paintArea(
    Canvas canvas,
    Size size,
    double baseline,
    Offset Function(int i) centerOf,
  ) {
    final centers = [for (var i = 0; i < points.length; i++) centerOf(i)];
    if (centers.length >= 2) {
      final fill = Path()
        ..moveTo(centers.first.dx, baseline)
        ..addPolygon(centers, false)
        ..lineTo(centers.last.dx, baseline)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );
      canvas.drawPath(
        Path()..addPolygon(centers, false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < points.length; i++) {
      final center = centers[i];
      final current = i == points.length - 1;
      final hot = i == hover;
      if (!current && !hot && points[i].value <= 0) {
        canvas.drawCircle(center, 2, Paint()..color = DDColors.border);
        continue;
      }
      if (current || hot) {
        canvas.drawCircle(
          center,
          hot ? 6 : 5,
          Paint()..color = color.withValues(alpha: 0.18),
        );
      }
      canvas.drawCircle(
        center,
        current || hot ? 3.2 : 2.4,
        Paint()..color = points[i].value <= 0 ? DDColors.border : color,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.color != color ||
        oldDelegate.variant != variant ||
        oldDelegate.hover != hover;
  }
}
