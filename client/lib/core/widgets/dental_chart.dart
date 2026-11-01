/// A premium clinical dental chart (odontogram): the whole mouth as
/// two naturally curved arches with 32 individually drawn permanent
/// teeth, plus the matching selected-tooth preview panel.
///
/// Anatomy is fixed regardless of the app's RTL text direction: the
/// patient's right side stays on the viewer's LEFT. Every quadrant is
/// numbered from the midline outward (1 = central incisor … 8 = third
/// molar). Teeth are drawn with simplified anatomical silhouettes —
/// incisors with flat cutting edges, canines with pointed crowns,
/// premolars in between, molars wide with three chewing cusps.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import '../utils/fa.dart';
import 'dd_widgets.dart';

// ---------------------------------------------------------------------------
// Tooth taxonomy
// ---------------------------------------------------------------------------

/// The four silhouette families of permanent teeth.
enum ToothSilhouette {
  incisor,
  lateralIncisor,
  canine,
  premolar,
  molar,
  thirdMolar,
}

/// Visual taxonomy of one tooth position (1–8) inside a quadrant:
/// its silhouette family, Persian clinical name and the relative
/// width / length of the drawing.
class DentalToothType {
  const DentalToothType(
    this.silhouette,
    this.faName, {
    required this.widthFactor,
    required this.lengthFactor,
  });

  final ToothSilhouette silhouette;

  /// Persian clinical name («ثنایای مرکزی» …).
  final String faName;

  /// Width along the arch, in tooth-size units.
  final double widthFactor;

  /// Crown-to-root length, in tooth-size units.
  final double lengthFactor;

  static const List<DentalToothType> _byNumber = [
    DentalToothType(ToothSilhouette.incisor, 'ثنایای مرکزی',
        widthFactor: 0.50, lengthFactor: 1.02),
    DentalToothType(ToothSilhouette.lateralIncisor, 'ثنایای کناری',
        widthFactor: 0.44, lengthFactor: 0.96),
    DentalToothType(ToothSilhouette.canine, 'نیش',
        widthFactor: 0.47, lengthFactor: 1.12),
    DentalToothType(ToothSilhouette.premolar, 'پرمولر اول',
        widthFactor: 0.53, lengthFactor: 0.95),
    DentalToothType(ToothSilhouette.premolar, 'پرمولر دوم',
        widthFactor: 0.55, lengthFactor: 0.93),
    DentalToothType(ToothSilhouette.molar, 'مولر اول',
        widthFactor: 0.65, lengthFactor: 0.94),
    DentalToothType(ToothSilhouette.molar, 'مولر دوم',
        widthFactor: 0.66, lengthFactor: 0.92),
    DentalToothType(ToothSilhouette.thirdMolar, 'مولر سوم (دندان عقل)',
        widthFactor: 0.60, lengthFactor: 0.84),
  ];

  /// The type of tooth [number] (1–8) inside any quadrant.
  static DentalToothType forNumber(int number) =>
      _byNumber[(number - 1).clamp(0, 7)];
}

// ---------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------

/// One placed tooth: silhouette size, center position on the chart
/// and the rotation that aims its crown at the bite plane.
class ToothPlacement {
  const ToothPlacement({
    required this.quadrant,
    required this.toothNumber,
    required this.center,
    required this.rotation,
    required this.width,
    required this.length,
  });

  final ToothQuadrant quadrant;
  final int toothNumber;

  /// Tooth-box center in chart coordinates.
  final Offset center;

  /// Radians; rotates the tooth so the crown (+y in the silhouette)
  /// faces the bite plane (the outward arch normal).
  final double rotation;

  /// Silhouette width (across the arch) and length (gum to bite).
  final double width;
  final double length;

  static const double _pad = 7;

  double get boxWidth => width + _pad * 2;
  double get boxHeight => length + _pad * 2;
  double get boxLeft => center.dx - boxWidth / 2;
  double get boxTop => center.dy - boxHeight / 2;

  /// Stable identity of the tooth, e.g. `upperRight-3`.
  String get key => '${quadrant.name}-$toothNumber';

  DentalToothType get type => DentalToothType.forNumber(toothNumber);

  bool get isUpper =>
      quadrant == ToothQuadrant.upperRight ||
      quadrant == ToothQuadrant.upperLeft;
}

/// Lays all 32 permanent teeth along two anatomically curved arches.
///
/// Both arches are half ellipses; the teeth are distributed by true
/// arc length (front teeth get narrower slots than molars), so the
/// chart stays proportionally correct at any window size. The tooth
/// size unit adapts so the arch is always fully used, never crowded.
class DentalChartGeometry {
  DentalChartGeometry(Size size)
      : bounds = size,
        placements = _layout(size);

  final Size bounds;
  final List<ToothPlacement> placements;

  // Arch design, as fractions of the chart box.
  static const double _archCenterY = 0.13; // ellipse center (top arch)
  static const double _archA = 0.43; // horizontal radius / width
  static const double _archB = 0.27; // vertical radius / height
  static const double _unitFromHeight = 0.14; // tooth unit / height
  static const double _minGapUnit = 0.10; // smallest interdental gap
  // Teeth stop ~12° short of the equator: the arch curve continues
  // as gum past the last molar, like a real dental chart.
  static const double _backAngle = math.pi * 168 / 180;

  static double chartHeightForWidth(double width) =>
      (width * 0.62).clamp(280.0, 520.0);

  static List<ToothPlacement> _layout(Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cyU = h * _archCenterY;
    final a = w * _archA;
    final b = h * _archB;

    // Arc-length table of the upper-left quarter: from the midline
    // (angle π/2, the deepest point of the dome) toward the back.
    const steps = 420;
    final angles = List<double>.filled(steps + 1, 0);
    final lengths = List<double>.filled(steps + 1, 0);
    var acc = 0.0;
    for (var i = 0; i <= steps; i++) {
      final t = math.pi / 2 + (i / steps) * (_backAngle - math.pi / 2);
      if (i > 0) {
        final px = cx + a * math.cos(t);
        final py = cyU + b * math.sin(t);
        final qx = cx + a * math.cos(angles[i - 1]);
        final qy = cyU + b * math.sin(angles[i - 1]);
        acc += Offset(px - qx, py - qy).distance;
      }
      angles[i] = t;
      lengths[i] = acc;
    }
    final available = acc;

    double thetaAt(double s) {
      var lo = 0;
      var hi = steps;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (lengths[mid] < s) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      return angles[lo.clamp(0, steps)];
    }

    // ---- pick the tooth unit so the arch is comfortably filled.
    const widthSum = 4.40; // Σ widthFactor of teeth 1–8
    final midGap = 0.06 * h * _unitFromHeight + 2;
    var unit = h * _unitFromHeight;
    final slack = available - midGap / 2 - widthSum * unit - 2;
    if (slack / 7 < _minGapUnit * unit) {
      unit = (available - midGap / 2 - 2) / (widthSum + 7 * _minGapUnit);
    }
    final gap = math.max(
        _minGapUnit * unit,
        (available - midGap / 2 - widthSum * unit - 2) / 7);

    // ---- place the eight teeth of one quadrant, midline → back.
    List<({Offset center, double rotation, double width, double length})>
        placeSide(bool viewerLeft) {
      final out = <({Offset center, double rotation, double width, double length})>[];
      var s = midGap / 2;
      for (var n = 1; n <= 8; n++) {
        final type = DentalToothType.forNumber(n);
        final width = type.widthFactor * unit;
        final length = type.lengthFactor * unit;
        final centerS = s + width / 2;
        var theta = thetaAt(centerS);
        if (!viewerLeft) theta = math.pi - theta; // mirror to the
        // viewer's right half
        final point =
            Offset(cx + a * math.cos(theta), cyU + b * math.sin(theta));
        final normal = Offset(math.cos(theta) / a, math.sin(theta) / b)
            .normalized();
        // Aim the local +y (crown) along the outward normal.
        final rotation = math.atan2(normal.dy, normal.dx) - math.pi / 2;
        out.add((center: point, rotation: rotation, width: width, length: length));
        s += width + gap;
      }
      return out;
    }

    final upperLeftSide = placeSide(true); // patient's upper right
    final upperRightSide = placeSide(false); // patient's upper left

    final teeth = <ToothPlacement>[];
    for (var i = 0; i < 8; i++) {
      final t = upperLeftSide[i];
      teeth.add(ToothPlacement(
        quadrant: ToothQuadrant.upperRight,
        toothNumber: i + 1,
        center: t.center,
        rotation: t.rotation,
        width: t.width,
        length: t.length,
      ));
    }
    for (var i = 0; i < 8; i++) {
      final t = upperRightSide[i];
      teeth.add(ToothPlacement(
        quadrant: ToothQuadrant.upperLeft,
        toothNumber: i + 1,
        center: t.center,
        rotation: t.rotation,
        width: t.width,
        length: t.length,
      ));
    }
    // The lower arch is the vertical mirror of the upper one: the
    // crown rotation flips with it (crowns face up, toward the bite).
    for (var i = 0; i < 8; i++) {
      final t = upperLeftSide[i];
      teeth.add(ToothPlacement(
        quadrant: ToothQuadrant.lowerRight,
        toothNumber: i + 1,
        center: Offset(t.center.dx, h - t.center.dy),
        rotation: _mirrorRotation(t.rotation),
        width: t.width,
        length: t.length,
      ));
    }
    for (var i = 0; i < 8; i++) {
      final t = upperRightSide[i];
      teeth.add(ToothPlacement(
        quadrant: ToothQuadrant.lowerLeft,
        toothNumber: i + 1,
        center: Offset(t.center.dx, h - t.center.dy),
        rotation: _mirrorRotation(t.rotation),
        width: t.width,
        length: t.length,
      ));
    }
    return teeth;
  }

  /// Rotation of a tooth mirrored vertically (upper → lower jaw):
  /// the crown keeps its horizontal aim but flips across the bite.
  static double _mirrorRotation(double r) => -r + math.pi;
}

extension on Offset {
  Offset normalized() {
    final l = distance;
    return l == 0 ? Offset.zero : this / l;
  }
}

// ---------------------------------------------------------------------------
// Silhouettes
// ---------------------------------------------------------------------------

/// Builds one unified tooth silhouette in local coordinates: the
/// origin is the tooth center, +y is the crown (bite) side and −y the
/// root (gum) side, so a single path can be filled and outlined
/// cleanly. [w] is the full width, [l] the full crown-to-root length.
Path buildToothPath(ToothSilhouette s, double w, double l) {
  final hw = w / 2;
  final hl = l / 2;
  final p = Path();

  switch (s) {
    case ToothSilhouette.incisor:
    case ToothSilhouette.lateralIncisor:
      const neck = 0.62;
      const rootFlank = 0.42;
      const rootTipX = 0.10;
      p
        ..moveTo(-hw * neck, -l * 0.10)
        // single tapered root with a rounded tip
        ..quadraticBezierTo(-hw * rootFlank, -l * 0.26, -hw * rootTipX, -hl * 0.96)
        ..quadraticBezierTo(0, -hl, hw * rootTipX, -hl * 0.96)
        ..quadraticBezierTo(hw * rootFlank, -l * 0.26, hw * neck, -l * 0.10)
        // crown: broad face ending in a flat cutting edge
        ..quadraticBezierTo(hw * 0.98, l * 0.02, hw * 0.95, l * 0.24)
        ..quadraticBezierTo(hw * 0.92, l * 0.44, hw * 0.72, l * 0.475)
        ..quadraticBezierTo(0, l * 0.52, -hw * 0.72, l * 0.475)
        ..quadraticBezierTo(-hw * 0.92, l * 0.44, -hw * 0.95, l * 0.24)
        ..quadraticBezierTo(-hw * 0.98, l * 0.02, -hw * neck, -l * 0.10)
        ..close();

    case ToothSilhouette.canine:
      const neck = 0.58;
      const rootFlank = 0.44;
      const rootTipX = 0.10;
      p
        ..moveTo(-hw * neck, -l * 0.08)
        // long single root — canines have the longest roots
        ..quadraticBezierTo(-hw * rootFlank, -l * 0.28, -hw * rootTipX, -hl * 0.96)
        ..quadraticBezierTo(0, -hl, hw * rootTipX, -hl * 0.96)
        ..quadraticBezierTo(hw * rootFlank, -l * 0.28, hw * neck, -l * 0.08)
        // crown tapering to a single pointed cusp
        ..quadraticBezierTo(hw * 0.96, l * 0.06, hw * 0.80, l * 0.28)
        ..quadraticBezierTo(hw * 0.55, l * 0.44, 0, l * 0.50)
        ..quadraticBezierTo(-hw * 0.55, l * 0.44, -hw * 0.80, l * 0.28)
        ..quadraticBezierTo(-hw * 0.96, l * 0.06, -hw * neck, -l * 0.08)
        ..close();

    case ToothSilhouette.premolar:
      const neck = 0.68;
      const rootFlank = 0.50;
      const rootTipX = 0.12;
      p
        ..moveTo(-hw * neck, -l * 0.10)
        ..quadraticBezierTo(-hw * rootFlank, -l * 0.24, -hw * rootTipX, -hl * 0.94)
        ..quadraticBezierTo(0, -hl * 0.98, hw * rootTipX, -hl * 0.94)
        ..quadraticBezierTo(hw * rootFlank, -l * 0.24, hw * neck, -l * 0.10)
        // two rounded cusps with a shallow notch between them
        ..quadraticBezierTo(hw * 1.00, l * 0.02, hw * 0.96, l * 0.26)
        ..quadraticBezierTo(hw * 0.93, l * 0.44, hw * 0.44, l * 0.475)
        ..quadraticBezierTo(hw * 0.22, l * 0.42, 0, l * 0.415)
        ..quadraticBezierTo(-hw * 0.22, l * 0.42, -hw * 0.44, l * 0.475)
        ..quadraticBezierTo(-hw * 0.93, l * 0.44, -hw * 0.96, l * 0.26)
        ..quadraticBezierTo(-hw * 1.00, l * 0.02, -hw * neck, -l * 0.10)
        ..close();

    case ToothSilhouette.molar:
    case ToothSilhouette.thirdMolar:
      const neck = 0.62;
      final scale = s == ToothSilhouette.thirdMolar ? 0.88 : 1.0;
      final hw2 = hw * scale;
      final l2 = l * scale;
      final hl2 = l2 / 2;
      p
        ..moveTo(-hw2 * neck, -l * 0.10)
        // two diverging roots meeting at a small furcation
        ..quadraticBezierTo(-hw2 * 0.46, -l2 * 0.22, -hw2 * 0.30, -hl2 * 0.88)
        ..quadraticBezierTo(-hw2 * 0.26, -hl2 * 1.02, -hw2 * 0.17, -hl2 * 0.90)
        ..quadraticBezierTo(-hw2 * 0.10, -l2 * 0.30, 0, -l2 * 0.14)
        ..quadraticBezierTo(hw2 * 0.10, -l2 * 0.30, hw2 * 0.17, -hl2 * 0.90)
        ..quadraticBezierTo(hw2 * 0.26, -hl2 * 1.02, hw2 * 0.30, -hl2 * 0.88)
        ..quadraticBezierTo(hw2 * 0.46, -l2 * 0.22, hw2 * neck, -l * 0.10)
        // wide chewing surface with three rounded cusps
        ..quadraticBezierTo(hw2 * 1.02, -l2 * 0.02, hw2 * 0.99, l2 * 0.22)
        ..quadraticBezierTo(hw2 * 0.97, l2 * 0.40, hw2 * 0.56, l2 * 0.47)
        ..quadraticBezierTo(hw2 * 0.38, l2 * 0.45, hw2 * 0.24, l2 * 0.425)
        ..quadraticBezierTo(hw2 * 0.10, l2 * 0.455, 0, l2 * 0.452)
        ..quadraticBezierTo(-hw2 * 0.10, l2 * 0.455, -hw2 * 0.24, l2 * 0.425)
        ..quadraticBezierTo(-hw2 * 0.38, l2 * 0.45, -hw2 * 0.56, l2 * 0.47)
        ..quadraticBezierTo(-hw2 * 0.97, l2 * 0.40, -hw2 * 0.99, l2 * 0.22)
        ..quadraticBezierTo(-hw2 * 1.02, -l2 * 0.02, -hw2 * neck, -l * 0.10)
        ..close();
  }
  return p;
}

// ---------------------------------------------------------------------------
// Painting
// ---------------------------------------------------------------------------

/// The full state-driven color palette of one tooth tile. Kept as a
/// small value class so a [TweenAnimationBuilder] can fade smoothly
/// between hover / select / default states.
class ToothPalette {
  const ToothPalette({
    required this.fill,
    required this.rootTint,
    required this.outline,
    required this.outlineWidth,
    required this.neckLine,
    required this.number,
    this.glow,
    this.glowElevation = 0,
  });

  final Color fill;
  final Color? rootTint;
  final Color outline;
  final double outlineWidth;
  final Color? neckLine;
  final Color number;
  final Color? glow;
  final double glowElevation;

  ToothPalette lerpTo(ToothPalette o, double t) => ToothPalette(
        fill: Color.lerp(fill, o.fill, t)!,
        rootTint: Color.lerp(rootTint ?? fill, o.rootTint ?? o.fill, t),
        outline: Color.lerp(outline, o.outline, t)!,
        outlineWidth: lerpDouble(outlineWidth, o.outlineWidth, t),
        neckLine: Color.lerp(neckLine ?? outline, o.neckLine ?? o.outline, t),
        number: Color.lerp(number, o.number, t)!,
        glow: Color.lerp(glow ?? const Color(0x00000000), o.glow ?? o.fill, t),
        glowElevation: lerpDouble(glowElevation, o.glowElevation, t),
      );

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

ToothPalette _paletteFor({
  required bool selected,
  required bool hover,
  required bool taken,
}) {
  if (taken) {
    return const ToothPalette(
      fill: Color(0xFFEFE9DE),
      rootTint: Color(0xFFE6DFD3),
      outline: Color(0xFFDCD2C2),
      outlineWidth: 1.1,
      neckLine: Color(0xFFDFD6C7),
      number: Color(0xFFB4AA9A),
    );
  }
  if (selected) {
    return const ToothPalette(
      fill: DDColors.accentSoft,
      rootTint: Color(0xFFD3E4E6),
      outline: DDColors.accent,
      outlineWidth: 1.8,
      neckLine: DDColors.accent,
      number: DDColors.accentDark,
      glow: DDColors.accent,
      glowElevation: 4,
    );
  }
  if (hover) {
    return const ToothPalette(
      fill: Color(0xFFFFFCF1),
      rootTint: DDColors.ivoryWarm,
      outline: Color(0xFFB39A73),
      outlineWidth: 1.6,
      neckLine: Color(0xFFDCC8AC),
      number: Color(0xFF7A6C58),
      glow: Color(0xFFD9A05B),
      glowElevation: 2,
    );
  }
  return const ToothPalette(
    fill: DDColors.ivory,
    rootTint: DDColors.ivoryWarm,
    outline: DDColors.toothLine,
    outlineWidth: 1.2,
    neckLine: Color(0xFFE8D8C2),
    number: Color(0xFF9A8C77),
  );
}

/// Draws one tooth silhouette with its state colors: soft glow,
/// ivory fill, warm root tint, cemento-enamel neck line, inner
/// sheen highlight and a delicate outline.
class ToothSilhouettePainter extends CustomPainter {
  const ToothSilhouettePainter({
    required this.silhouette,
    required this.width,
    required this.length,
    required this.palette,
  });

  final ToothSilhouette silhouette;
  final double width;
  final double length;
  final ToothPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildToothPath(silhouette, width, length)
        .shift(Offset(size.width / 2, size.height / 2));

    // Soft colored glow behind the tooth for hover / selection.
    final glow = palette.glow;
    if (glow != null && palette.glowElevation > 0) {
      canvas.drawShadow(path, glow.withValues(alpha: 0.55),
          palette.glowElevation, false);
    }

    canvas.drawPath(path, Paint()..color = palette.fill);

    // Warm tint on the root half — teeth read as crown + root.
    final rootTint = palette.rootTint;
    if (rootTint != null) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height / 2 - length * 0.09),
        Paint()..color = rootTint.withValues(alpha: 0.55),
      );
      // Inner sheen highlight on the crown's upper-left.
      canvas.drawCircle(
        Offset(size.width / 2 - width * 0.14, size.height / 2 + length * 0.08),
        width * 0.42,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.restore();
    }

    // Cemento-enamel junction — a faint curve at the crown neck.
    final neck = palette.neckLine;
    if (neck != null) {
      canvas.save();
      canvas.clipPath(path);
      final neckY = size.height / 2 - length * 0.10;
      canvas.drawPath(
        Path()
          ..moveTo(size.width / 2 - width * 0.58, neckY)
          ..quadraticBezierTo(size.width / 2, neckY - length * 0.05,
              size.width / 2 + width * 0.58, neckY),
        Paint()
          ..color = neck.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = palette.outlineWidth,
    );
  }

  @override
  bool shouldRepaint(ToothSilhouettePainter old) =>
      old.silhouette != silhouette ||
      old.width != width ||
      old.length != length ||
      old.palette.fill != palette.fill ||
      old.palette.outline != palette.outline ||
      old.palette.glow != palette.glow ||
      old.palette.glowElevation != palette.glowElevation ||
      old.palette.rootTint != palette.rootTint ||
      old.palette.number != palette.number ||
      old.palette.outlineWidth != palette.outlineWidth ||
      old.palette.neckLine != palette.neckLine;
}

/// Backdrop of the chart: the pale mouth cavity, the two gum arches
/// hugging the tooth roots and the dashed central midline.
class ChartBackdropPainter extends CustomPainter {
  const ChartBackdropPainter({
    required this.size,
    required this.unit,
  });

  final Size size;
  final double unit;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final a = w * DentalChartGeometry._archA;
    final b = h * DentalChartGeometry._archB;

    // Pale cavity wash behind both arches.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h / 2),
        width: w * 0.90,
        height: h * 0.76,
      ),
      Paint()..color = DDColors.mouthWash,
    );

    // Gum bands: arcs offset behind the tooth root tips, with a
    // deeper pink inner edge for gentle depth.
    void gumBand(double centerY, bool upper) {
      final delta = unit * 0.50;
      final innerDelta = delta + unit * 0.30;

      Path segment(double ra, double rb) {
        final rect = Rect.fromCenter(
          center: Offset(cx, centerY),
          width: ra * 2,
          height: rb * 2,
        );
        // Explicit start point so no stray connecting line is added.
        final start = Offset(
          cx + (upper ? ra : -ra),
          centerY,
        );
        return Path()
          ..moveTo(start.dx, start.dy)
          ..arcTo(rect, upper ? 0 : math.pi, math.pi, false);
      }

      canvas.drawPath(
        segment(a - delta, b - delta),
        Paint()
          ..color = DDColors.gum.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.40
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        segment(a - innerDelta, b - innerDelta),
        Paint()
          ..color = DDColors.gumDeep.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    gumBand(h * DentalChartGeometry._archCenterY, true);
    gumBand(h - h * DentalChartGeometry._archCenterY, false);

    // Central midline between the two central incisors.
    final dash = Path();
    var y = h * 0.155;
    while (y < h * 0.845) {
      dash.moveTo(cx, y);
      dash.lineTo(cx, y + 4);
      y += 9;
    }
    canvas.drawPath(
      dash,
      Paint()
        ..color = DDColors.border.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(ChartBackdropPainter old) =>
      old.size != size || old.unit != unit;
}

// ---------------------------------------------------------------------------
// Interactive tooth tile
// ---------------------------------------------------------------------------

class _PaletteTween extends Tween<ToothPalette> {
  _PaletteTween({required super.begin, required super.end});

  @override
  ToothPalette lerp(double t) => begin!.lerpTo(end!, t);
}

/// One interactive tooth of the chart: hover glow, click / keyboard
/// selection, a clinical tooltip, smooth color fades and a small
/// tooth number rendered upright regardless of the tooth's tilt.
class _ToothTile extends StatefulWidget {
  const _ToothTile({
    required this.placement,
    required this.selected,
    required this.taken,
    required this.onPick,
  });

  final ToothPlacement placement;
  final bool selected;
  final bool taken;
  final void Function(ToothQuadrant quadrant, int toothNumber) onPick;

  @override
  State<_ToothTile> createState() => _ToothTileState();
}

class _ToothTileState extends State<_ToothTile> {
  bool _hovered = false;
  bool _focused = false;
  ToothPalette? _shown;

  bool get _taken => widget.taken;

  @override
  Widget build(BuildContext context) {
    final p = widget.placement;
    final target = _paletteFor(
      selected: widget.selected,
      hover: _hovered,
      taken: _taken,
    );
    final tween = _PaletteTween(begin: _shown ?? target, end: target);
    _shown = target;

    final tooltip = _taken
        ? '${S.toothAlreadyInSession} (${p.quadrant.faLabel}، '
            '${S.toothNumber} ${faDigit(p.toothNumber)})'
        : '${p.quadrant.faLabel}، ${S.toothNumber} ${faDigit(p.toothNumber)}';

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 250),
      child: MouseRegion(
        cursor:
            _taken ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          canRequestFocus: !_taken,
          descendantsAreFocusable: false,
          onFocusChange: (v) => setState(() => _focused = v),
          onKeyEvent: (node, event) {
            if (!_taken &&
                event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.space)) {
              widget.onPick(p.quadrant, p.toothNumber);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _taken ? null : () => widget.onPick(p.quadrant, p.toothNumber),
            child: AnimatedScale(
              scale: widget.selected ? 1.07 : (_hovered ? 1.04 : 1.0),
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: SizedBox(
                width: p.boxWidth,
                height: p.boxHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Keyboard focus indicator: a quiet rounded ring
                    // around the tooth, unrotated.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            border: _focused
                                ? Border.all(color: DDColors.accent)
                                : Border.all(color: Colors.transparent),
                          ),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: p.rotation,
                      child: TweenAnimationBuilder<ToothPalette>(
                        tween: tween,
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOut,
                        builder: (context, palette, _) => Stack(
                          children: [
                            CustomPaint(
                              size: Size(p.boxWidth, p.boxHeight),
                              painter: ToothSilhouettePainter(
                                silhouette: p.type.silhouette,
                                width: p.width,
                                length: p.length,
                                palette: palette,
                              ),
                            ),
                            // The tooth number stays upright at any
                            // tilt and fades with the palette.
                            if (!_taken)
                              Align(
                                alignment: const Alignment(0, 0.50),
                                child: Transform.rotate(
                                  angle: -p.rotation,
                                  child: Text(
                                    faDigit(p.toothNumber),
                                    style: TextStyle(
                                      fontSize:
                                          (p.width * 0.40).clamp(9.0, 14.0),
                                      fontWeight: FontWeight.w700,
                                      height: 1,
                                      color: palette.number,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The chart
// ---------------------------------------------------------------------------

/// The full-mouth dental chart. All 32 permanent teeth along two
/// curved arches, gum bands and midline, with hover, selection,
/// tooltip, focus and click interactions per tooth.
class DentalChart extends StatelessWidget {
  const DentalChart({
    super.key,
    required this.selectedQuadrant,
    required this.selectedToothNumber,
    required this.takenTeeth,
    required this.onToothPicked,
  });

  /// Currently selected tooth; null = nothing selected.
  final ToothQuadrant? selectedQuadrant;
  final int? selectedToothNumber;

  /// Teeth already treated in this session — drawn muted and not
  /// selectable again.
  final Set<String> takenTeeth;
  final void Function(ToothQuadrant quadrant, int toothNumber) onToothPicked;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final geo = DentalChartGeometry(size);
      final unit = geo.placements.isEmpty
          ? size.height * 0.12
          : geo.placements.first.width /
              DentalToothType.forNumber(1).widthFactor;

      return SizedBox.fromSize(
        size: size,
        child: Directionality(
          // The mouth is anatomically fixed: the patient's right
          // stays on the viewer's left even in the RTL interface.
          textDirection: TextDirection.ltr,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: ChartBackdropPainter(size: size, unit: unit),
                ),
              ),
              for (final p in geo.placements)
                Positioned(
                  left: p.boxLeft,
                  top: p.boxTop,
                  width: p.boxWidth,
                  height: p.boxHeight,
                  child: _ToothTile(
                    placement: p,
                    selected: p.quadrant == selectedQuadrant &&
                        p.toothNumber == selectedToothNumber,
                    taken: takenTeeth.contains(p.key),
                    onPick: onToothPicked,
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Preview
// ---------------------------------------------------------------------------

/// A standalone drawing of one tooth with its true silhouette — used
/// for the large selected-tooth illustration in the preview panel.
class ToothShape extends StatelessWidget {
  const ToothShape({
    super.key,
    required this.quadrant,
    required this.toothNumber,
    this.unit = 64,
    this.selected = false,
    this.muted = false,
  });

  final ToothQuadrant quadrant;
  final int toothNumber;

  /// Size unit; the silhouette is [unit] × widthFactor wide and
  /// [unit] × lengthFactor long.
  final double unit;

  final bool selected;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final type = DentalToothType.forNumber(toothNumber);
    final width = type.widthFactor * unit;
    final length = type.lengthFactor * unit;
    final palette = muted
        ? const ToothPalette(
            fill: Color(0xFFF4EFE6),
            rootTint: Color(0xFFEDE6D8),
            outline: Color(0xFFDDD3C2),
            outlineWidth: 1.2,
            neckLine: Color(0xFFE4DACA),
            number: Color(0xFFC2B8A6),
          )
        : _paletteFor(selected: selected, hover: false, taken: false);

    return SizedBox(
      width: width + 14,
      height: length + 14,
      child: CustomPaint(
        painter: ToothSilhouettePainter(
          silhouette: type.silhouette,
          width: width,
          length: length,
          palette: palette,
        ),
      ),
    );
  }
}

/// The selected-tooth preview panel shown beside the dental chart:
/// an elegant empty state before a tooth is picked, and the full
/// identity of the picked tooth afterwards — large illustration,
/// quadrant, number, type and a linking accent indicator.
class ToothPreviewPanel extends StatelessWidget {
  const ToothPreviewPanel({
    super.key,
    required this.quadrant,
    required this.toothNumber,
  });

  final ToothQuadrant? quadrant;
  final int? toothNumber;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // A narrow side panel stacks vertically; a wide panel (stacked
      // under the chart on small windows) arranges horizontally.
      final wide = constraints.maxWidth > 320;
      return Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DDColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: DDColors.border),
        ),
        child: (quadrant == null || toothNumber == null)
            ? _emptyState()
            : _selectedState(quadrant!, toothNumber!, wide),
      );
    });
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ToothShape(
              quadrant: ToothQuadrant.upperRight,
              toothNumber: 1,
              unit: 46,
              muted: true,
            ),
            const SizedBox(height: 14),
            Text(
              S.selectToothPrompt,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: DDColors.textMuted,
                height: 1.9,
              ),
            ),
          ],
        ),
      );

  Widget _selectedState(ToothQuadrant q, int n, bool wide) {
    final type = DentalToothType.forNumber(n);
    final illustration = Container(
      width: 118,
      height: 128,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: DDColors.accentSoft,
        shape: BoxShape.circle,
      ),
      child: ToothShape(
        quadrant: q,
        toothNumber: n,
        unit: 82,
        selected: true,
      ),
    );

    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.faLabel,
          style: const TextStyle(fontSize: 12.5, color: DDColors.textMuted),
        ),
        const SizedBox(height: 3),
        Text(
          '${S.toothNumber} ${faDigit(n)}',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        DDChip(
          label: type.faName,
          backgroundColor: DDColors.accentSoft,
          foregroundColor: DDColors.accentDark,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 3,
              decoration: BoxDecoration(
                color: DDColors.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              S.markedInChart,
              style: TextStyle(fontSize: 10.5, color: DDColors.textMuted),
            ),
          ],
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: DDColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            const Text(
              S.selectedTooth,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: DDColors.accentDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: wide
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      illustration,
                      const SizedBox(width: 18),
                      Flexible(child: identity),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      illustration,
                      const SizedBox(height: 10),
                      identity,
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
