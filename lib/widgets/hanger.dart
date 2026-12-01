import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'logo.dart';

/// Where a dress's shoulders are, so the hanger can sit exactly inside them.
/// Both numbers are measured from the dress photo itself (see DressRaster).
class HangerFit {
  const HangerFit({
    this.neckX = 0.5,
    this.armHalf = 0.22,
    this.neckHalf = 0.1,
    this.open = false,
    this.top,
  });

  /// The dress's top edge, measured from its photo: for [top.length] evenly
  /// spaced columns across the picture, the height of the first opaque pixel
  /// (a fraction of the picture's height). The hanger arms follow it, so the
  /// dress really hangs on them.
  final List<double>? top;

  /// The middle of the neckline, as a fraction of the dress's width.
  final double neckX;

  /// True for dresses with a wide-open neck and only thin straps on the
  /// shoulders: the hanger arms then show between the straps.
  final bool open;

  /// Half the width of the neck opening, as a fraction of the dress's width.
  /// The hanger's neck block is sized to fit inside it.
  final double neckHalf;

  /// How far each hanger arm reaches from the middle, as a fraction of the
  /// dress's width. Short enough that the arm ends stay inside the shoulders.
  final double armHalf;

  static const HangerFit standard = HangerFit();
}

/// The hanger is painted in two layers around the dress: the arms go behind
/// it (inside the shoulders), the hook and neck block go in front, sunk into
/// the neck opening so the hanger sits *in* the dress.
enum HangerPart { all, back, front }

/// How far the neck block sinks into the dress's neckline (layout units).
const double _sink = 19;

/// Paints the VANGYO hanger in a canvas of [size] (the 200 x 350 hanger layout).
///
/// [dress] is where the dress sits, in the same pixels as [size]. Paint
/// [HangerPart.back] before the dress and [HangerPart.front] after it.
void paintVangyoHanger(
  Canvas canvas,
  Size size, {
  Rect? dress,
  HangerFit fit = HangerFit.standard,
  HangerPart part = HangerPart.all,
}) {
  final s = size.width / 200;
  canvas.save();
  canvas.scale(s);
  canvas.translate(0, 30); // the layout starts 30 units above the dress
  paintHangerUnits(
    canvas,
    dress: dress == null
        ? null
        : Rect.fromLTRB(
            dress.left / s,
            dress.top / s - 30,
            dress.right / s,
            dress.bottom / s - 30,
          ),
    fit: fit,
    part: part,
  );
  canvas.restore();
}

/// The same, in the 200-unit space where the ring is at (100, -14).
void paintHangerUnits(
  Canvas canvas, {
  Rect? dress,
  HangerFit fit = HangerFit.standard,
  HangerPart part = HangerPart.all,
}) {
  final d = dress ?? const Rect.fromLTWH(35, 22, 130, 270);
  if (part != HangerPart.front && !_paintShoulderArms(canvas, d, fit)) {
    _paintArms(canvas, d, fit);
  }
  if (part != HangerPart.back) {
    // The arms show through the neck opening of every dress (half of each arm);
    // the other half is inside the dress.
    if (!fit.open) {
      // The part inside the neck opening is in front of the dress's back.
      final half = (fit.neckHalf * d.width * 1.25).clamp(9.0, 44.0);
      if (!_paintShoulderArms(
        canvas,
        d,
        fit,
        clip: Rect.fromLTRB(100 - half, -20, 100 + half, 400),
      )) {
        _paintArms(canvas, d, fit, tuckedIn: true);
      }
    }
    _paintHookAndNeck(canvas, d, fit);
  }
}

/// The top edge of the dress at x, in layout units (null if not measured).
double? _edgeY(Rect d, HangerFit fit, double x) {
  final t = fit.top;
  if (t == null || t.length < 2) return null;
  final f = ((x - d.left) / d.width).clamp(0.0, 1.0) * (t.length - 1);
  final i = f.floor().clamp(0, t.length - 2);
  final v = t[i] + (t[i + 1] - t[i]) * (f - i);
  return d.top + v * d.height;
}

/// The arms as two tapering lacquered shapes that follow the shoulder line:
/// thick at the neck block, thinner towards the shoulders, half of each arm
/// above the dress's shoulder line and the end sunk in under the fabric.
/// Returns false (and paints nothing) if the dress has not been measured.
bool _paintShoulderArms(Canvas canvas, Rect d, HangerFit fit, {Rect? clip}) {
  if (fit.top == null) return false;
  const cx = 100.0;
  final reach = fit.armHalf * d.width * 0.92;
  final neckEdge = (fit.neckHalf * d.width * 1.25).clamp(9.0, 44.0);
  final hubY = 17.0 + _sink + 1.5;

  for (final sgn in [-1.0, 1.0]) {
    double edge(double dx) => _edgeY(d, fit, cx + sgn * dx) ?? hubY;
    // The centre line: neck block, the corner of the neckline, then along the
    // shoulder, sinking in at the end.
    final spine = <Offset>[
      Offset(cx + sgn * 2, hubY),
      Offset(cx + sgn * neckEdge * 0.55, (hubY + edge(neckEdge)) / 2),
      Offset(cx + sgn * neckEdge, edge(neckEdge) + 0.2),
      Offset(
        cx + sgn * (neckEdge + (reach - neckEdge) * 0.5),
        edge(neckEdge + (reach - neckEdge) * 0.5) + 0.8,
      ),
      Offset(cx + sgn * reach, edge(reach) + 3.4),
    ];
    const thick = [10.0, 8.0, 6.2, 4.6, 3.4];

    // Smooth it (Catmull-Rom), then give it a width.
    final centre = <Offset>[];
    final width = <double>[];
    for (var i = 0; i < spine.length - 1; i++) {
      final p0 = spine[math.max(0, i - 1)];
      final p1 = spine[i];
      final p2 = spine[i + 1];
      final p3 = spine[math.min(spine.length - 1, i + 2)];
      for (var k = 0; k < 8; k++) {
        final t = k / 8;
        final t2 = t * t;
        final t3 = t2 * t;
        centre.add(
          Offset(
            0.5 *
                ((2 * p1.dx) +
                    (-p0.dx + p2.dx) * t +
                    (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 +
                    (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3),
            0.5 *
                ((2 * p1.dy) +
                    (-p0.dy + p2.dy) * t +
                    (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 +
                    (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3),
          ),
        );
        width.add(thick[i] + (thick[i + 1] - thick[i]) * t);
      }
    }
    centre.add(spine.last);
    width.add(thick.last);

    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i < centre.length; i++) {
      final a = centre[math.max(0, i - 1)];
      final b = centre[math.min(centre.length - 1, i + 1)];
      final dir = b - a;
      final len = dir.distance == 0 ? 1.0 : dir.distance;
      final n = Offset(-dir.dy / len, dir.dx / len); // points downward
      final up = n.dy > 0 ? -n : n;
      upper.add(centre[i] + up * (width[i] / 2));
      lower.add(centre[i] - up * (width[i] / 2));
    }
    final shape = Path()..moveTo(upper.first.dx, upper.first.dy);
    for (final p in upper.skip(1)) {
      shape.lineTo(p.dx, p.dy);
    }
    for (final p in lower.reversed) {
      shape.lineTo(p.dx, p.dy);
    }
    shape.close();

    canvas.save();
    if (clip != null) canvas.clipRect(clip);
    final bounds = shape.getBounds();
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3C3C3C), Color(0xFF0A0A0A), Color(0xFF000000)],
          stops: [0, 0.45, 1],
        ).createShader(bounds),
    );
    // A thin highlight along the top edge, like lacquer catching the light.
    final edgeLine = Path()..moveTo(upper.first.dx, upper.first.dy);
    for (final p in upper.skip(1)) {
      edgeLine.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      edgeLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x66FFFFFF),
    );
    canvas.restore();
  }
  return true;
}

// ── the black arms, resting inside the shoulders ──
void _paintArms(Canvas canvas, Rect d, HangerFit fit, {bool tuckedIn = false}) {
  const cx = 100.0;
  final reach = fit.armHalf * d.width * 0.92; // the end stays inside the dress
  final endY = d.top + (fit.open ? 0.02 : 0.045) * d.height;
  final arms = Path()
    ..moveTo(cx - 7, 17 + _sink)
    ..quadraticBezierTo(cx - reach * 0.5, 18.5 + _sink, cx - reach, endY)
    ..moveTo(cx + 7, 17 + _sink)
    ..quadraticBezierTo(cx + reach * 0.5, 18.5 + _sink, cx + reach, endY);
  void lacquer(double w, Color c, [Offset shift = Offset.zero]) {
    canvas.drawPath(
      arms.shift(shift),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = c,
    );
  }

  if (tuckedIn) {
    // Only the part inside the neck opening shows; from there on the arm goes
    // in under the dress (the rest of it is hidden inside).
    final half = fit.neckHalf * d.width * 1.25;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(cx - half, -20, cx + half, 400));
  }
  lacquer(5.2, const Color(0xFF050505));
  lacquer(3.4, const Color(0xFF262626), const Offset(-0.3, -0.5));
  lacquer(1.0, const Color(0xAA8A8A8A), const Offset(-0.9, -1.3));
  if (tuckedIn) canvas.restore();
}

// ── the chrome hook and the neck block, in front of the dress ──
void _paintHookAndNeck(Canvas canvas, Rect d, HangerFit fit) {
  const cx = 100.0;

  // ── the chrome hook: a swivel curled round the rail ──
  const hook = Offset(cx, -14); // the rail runs through the middle of the hook
  final wire = Path()
    ..moveTo(cx, 2 + _sink)
    ..lineTo(cx, hook.dy + 8)
    ..arcTo(
      Rect.fromCircle(center: hook, radius: 8),
      math.pi / 2,
      math.pi * 1.62,
      false,
    );
  void chrome(double w, Color c, [Offset shift = Offset.zero]) {
    canvas.drawPath(
      wire.shift(shift),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = c,
    );
  }

  chrome(4.4, const Color(0xFF50565E));
  chrome(3.2, const Color(0xFFB4BAC2));
  chrome(1.2, const Color(0xFFFAFCFF), const Offset(-0.5, -0.6));

  const collar = Rect.fromLTWH(96.5, -4, 7, 8); // the swivel stays at the rail
  canvas.drawRRect(
    RRect.fromRectAndRadius(collar, const Radius.circular(2)),
    Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF6A7078),
          Color(0xFFF2F5F8),
          Color(0xFF8E959D),
          Color(0xFF50565E),
        ],
        stops: [0, 0.35, 0.7, 1],
      ).createShader(collar),
  );

  // ── the neck block, with the VANGYO logo ──
  // sized to fit inside this dress's neck opening, and sunk into it
  final half = (fit.neckHalf * d.width * 0.75).clamp(6.5, 8.5);
  final block = Rect.fromLTRB(cx - half, 1.5 + _sink, cx + half, 20 + _sink);
  final plate = RRect.fromRectAndRadius(block, const Radius.circular(4.5));
  canvas.drawRRect(
    plate,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1C1C1C), Color(0xFF000000)],
      ).createShader(block),
  );
  canvas.drawRRect(
    plate,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x66FFFFFF),
  );
  // a soft highlight along the top edge, like lacquer catching the light
  canvas.drawLine(
    Offset(cx - half * 0.6, 3.6 + _sink),
    Offset(cx + half * 0.6, 3.6 + _sink),
    Paint()
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x55FFFFFF),
  );
  final logo = half * 1.3;
  canvas.save();
  canvas.translate(cx - logo / 2, 10.6 + _sink - logo * 0.51);
  VangyoMarkPainter(kWhite).paint(canvas, Size(logo, logo));
  canvas.restore();
}
