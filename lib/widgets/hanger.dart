import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'logo.dart';

/// Where a dress's shoulders are, so the hanger can sit exactly inside them.
/// Both numbers are measured from the dress photo itself (see DressRaster).
class HangerFit {
  const HangerFit({this.neckX = 0.5, this.armHalf = 0.22});

  /// The middle of the neckline, as a fraction of the dress's width.
  final double neckX;

  /// How far each hanger arm reaches from the middle, as a fraction of the
  /// dress's width. Short enough that the arm ends stay inside the shoulders.
  final double armHalf;

  static const HangerFit standard = HangerFit();
}

/// Paints the VANGYO hanger in a canvas of [size] (the 200 x 350 hanger layout).
///
/// [dress] is where the dress sits, in the same pixels as [size]. The hanger is
/// drawn first and the dress over it, so only the chrome hook, the neck and the
/// logo plate show above the neckline, and the black arms rest inside the
/// shoulders.
void paintVangyoHanger(
  Canvas canvas,
  Size size, {
  Rect? dress,
  HangerFit fit = HangerFit.standard,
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
  );
  canvas.restore();
}

/// The same, in the 200-unit space where the ring is at (100, -14).
void paintHangerUnits(
  Canvas canvas, {
  Rect? dress,
  HangerFit fit = HangerFit.standard,
}) {
  final d = dress ?? const Rect.fromLTWH(35, 22, 130, 270);
  const cx = 100.0;

  // ── the black arms, resting inside the shoulders ──
  final reach = fit.armHalf * d.width;
  final endY = d.top + 0.045 * d.height;
  final arms = Path()
    ..moveTo(cx - 7, 17)
    ..quadraticBezierTo(cx - reach * 0.5, 18.5, cx - reach, endY)
    ..moveTo(cx + 7, 17)
    ..quadraticBezierTo(cx + reach * 0.5, 18.5, cx + reach, endY);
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

  lacquer(5.2, const Color(0xFF050505));
  lacquer(3.4, const Color(0xFF262626), const Offset(-0.3, -0.5));
  lacquer(1.0, const Color(0xAA8A8A8A), const Offset(-0.9, -1.3));

  // ── the chrome hook: a swivel curled round the rail ──
  const hook = Offset(cx, -14); // the rail runs through the middle of the hook
  final wire = Path()
    ..moveTo(cx, 2)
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

  const collar = Rect.fromLTWH(96.5, -4, 7, 8);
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
  const block = Rect.fromLTRB(88.5, 1.5, 111.5, 20);
  final plate = RRect.fromRectAndRadius(block, const Radius.circular(4.5));
  canvas.drawRRect(
    plate,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3C3C3C), Color(0xFF0E0E0E), Color(0xFF000000)],
        stops: [0, 0.45, 1],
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
    const Offset(93, 3.6),
    const Offset(107, 3.6),
    Paint()
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x55FFFFFF),
  );
  canvas.save();
  canvas.translate(cx - 7, 10.6 - 7.2);
  VangyoMarkPainter(kWhite).paint(canvas, const Size(14, 14));
  canvas.restore();
}
