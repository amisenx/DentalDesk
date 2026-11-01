import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import '../utils/fa.dart';
import '../utils/jalali.dart';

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

/// A custom-painted monthly line chart in the apricot palette, built
/// for RTL reading: the oldest month sits on the right, the current
/// month on the left — the natural Persian timeline direction.
///
/// A smooth apricot polyline connects the months over a soft
/// gradient fill; the current month's dot is emphasized. Hovering a
/// month shows a tooltip with the exact value. When every month is
/// zero the chart degrades to a quiet empty state.
class DDLineChart extends StatelessWidget {
  const DDLineChart({
    super.key,
    required this.points,
    required this.unit,
    this.money = false,
    this.chartHeight = 150,
  });

  /// Months from oldest to newest. The last point is treated as the
  /// current month.
  final List<DDLineChartPoint> points;

  /// Persian unit of the measured value («بیمار» / «تومان»).
  final String unit;

  /// Whether values are money (tooltip uses the money formatter).
  final bool money;

  final double chartHeight;

  bool get _isEmpty => points.every((p) => p.value <= 0);

  num get _maxValue {
    num max = 0;
    for (final p in points) {
      if (p.value > max) max = p.value;
    }
    return max <= 0 ? 1 : max;
  }

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return _emptyState();
    }

    if (_isEmpty) {
      return SizedBox(
        height: chartHeight + 26,
        child: _emptyState(),
      );
    }

    return Directionality(
      // The line area is laid out right-to-left so the timeline reads
      // from the oldest month (right) to the newest month (left).
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: chartHeight,
            child: CustomPaint(
              painter: _LinePainter(
                points: points,
                maxValue: _maxValue,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: _LineSlice(
                        message: _tooltip(points[i]),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Month labels — RTL row, first child rightmost.
          Row(
            children: [
              for (final p in points)
                Expanded(
                  child: Tooltip(
                    message: _tooltip(p),
                    waitDuration: const Duration(milliseconds: 200),
                    child: Text(
                      p.monthName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: DDColors.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _tooltip(DDLineChartPoint p) {
    final value = money
        ? faMoney(p.value)
        : '${faDigits('${p.value}')} $unit';
    return '${p.title} — $value';
  }

  Widget _emptyState() {
    return const Center(
      child: Text(
        S.emptyChart,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: DDColors.textMuted,
        ),
      ),
    );
  }
}

/// The interactive slice of one month: covers the full column width,
/// shows the value tooltip on hover and a soft apricot wash under the
/// pointer.
class _LineSlice extends StatefulWidget {
  const _LineSlice({required this.message});

  final String message;

  @override
  State<_LineSlice> createState() => _LineSliceState();
}

class _LineSliceState extends State<_LineSlice> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Tooltip(
        message: widget.message,
        waitDuration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered
              ? DDColors.primarySoft.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
      ),
    );
  }
}

/// Paints the line: one dot per month (RTL — index 0 at the right
/// edge, the current month at the left), connected by a smooth apricot
/// polyline over a soft gradient fill. A thin baseline runs under the
/// plot.
class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.points,
    required this.maxValue,
  });

  final List<DDLineChartPoint> points;
  final num maxValue;

  static const double _dotRadius = 3;
  static const double _headroom = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height - 1;
    final plotHeight = size.height - _headroom;
    final columnWidth = size.width / points.length;

    // RTL: index 0 (oldest) is the right-most column center.
    Offset centerOf(int i) => Offset(
          size.width - (i + 0.5) * columnWidth,
          baseline - (points[i].value / maxValue) * plotHeight,
        );

    final centers = [
      for (var i = 0; i < points.length; i++) centerOf(i),
    ];

    // Hairline baseline.
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()..color = DDColors.border,
    );

    // Soft apricot fill under the polyline, fading towards the
    // baseline.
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
              DDColors.primary.withValues(alpha: 0.16),
              DDColors.primary.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );
    }

    // The connecting polyline.
    if (centers.length >= 2) {
      final line = Path()..addPolygon(centers, false);
      canvas.drawPath(
        line,
        Paint()
          ..color = DDColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final center = centers[i];
      final isCurrent = i == points.length - 1;

      if (point.value <= 0) {
        // Quiet ghost dot on zero months so the timeline stays legible.
        canvas.drawCircle(
          center,
          _dotRadius - 0.5,
          Paint()..color = DDColors.border,
        );
        continue;
      }

      if (isCurrent) {
        // Soft halo under the current month's dot.
        canvas.drawCircle(
          center,
          _dotRadius + 3,
          Paint()..color = DDColors.primary.withValues(alpha: 0.18),
        );
      }

      canvas.drawCircle(
        center,
        _dotRadius,
        Paint()..color = DDColors.primary,
      );

      // The exact value sits above every non-zero dot.
      final label = faDigits('${point.value}');
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: isCurrent ? DDColors.primaryDark : DDColors.textMuted,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: columnWidth);

      final labelY = (center.dy - painter.height - _dotRadius - 2)
          .clamp(0.0, baseline - painter.height);

      painter.paint(
        canvas,
        Offset(
          center.dx - painter.width / 2,
          labelY,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.maxValue != maxValue;
  }
}
