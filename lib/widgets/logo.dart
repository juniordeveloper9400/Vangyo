import 'package:flutter/material.dart';

/// The VANGYO mark: a bold V with a clothes hanger sitting on top of it.
/// The hanger's arms run from the tips of the V up to a hook.
class VangyoMark extends StatelessWidget {
  const VangyoMark({super.key, this.size = 32, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'VANGYO',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: VangyoMarkPainter(color),
      ),
    );
  }
}

class VangyoMarkPainter extends CustomPainter {
  const VangyoMarkPainter(this.color);

  final Color color;

  /// The mark is drawn on a 32 x 32 grid.
  static Path vPath() => Path()
    ..moveTo(7.5, 14)
    ..lineTo(16, 29.5)
    ..lineTo(24.5, 14);

  /// A wire hanger: a hook, a neck and two arms that rest on the tips of the V.
  static Path hangerPath() => Path()
    ..moveTo(2.5, 15.5)
    ..lineTo(16, 8.2)
    ..lineTo(29.5, 15.5)
    ..moveTo(16, 8.2)
    ..lineTo(16, 6.4)
    ..cubicTo(16, 4.5, 17.3, 3, 19, 3)
    ..cubicTo(20.7, 3, 21.9, 4.3, 21.9, 5.8);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawPath(hangerPath(), base..strokeWidth = 2);
    canvas.drawPath(vPath(), base..strokeWidth = 4.2);
    canvas.restore();
  }

  @override
  bool shouldRepaint(VangyoMarkPainter old) => old.color != color;
}

/// The mark and the VANGYO wordmark side by side. The opening splash shows the
/// whole lockup; the navbar shows only the mark ([showName] false), so the
/// splash logo can fly straight into the navbar and leave its name behind.
class LogoLockup extends StatelessWidget {
  const LogoLockup({
    super.key,
    this.markAngle = 0,
    this.showName = true,
    this.nameOpacity = 1,
    this.color = Colors.white,
  });

  /// Swings the mark (and its hanger) around the hook, in radians.
  final double markAngle;

  /// False: just the mark, with no name.
  final bool showName;

  /// Fades the name (the splash fades it out as the logo flies up).
  final double nameOpacity;

  /// The colour of the mark and the name.
  final Color color;

  static const double markSize = 30;
  static const double gap = 10;
  static const TextStyle textStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w900,
    letterSpacing: 4,
    color: Colors.white,
  );

  /// Natural width of the lockup (height is [markSize]).
  static double get width {
    final tp = TextPainter(
      text: const TextSpan(text: 'VANGYO', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    return markSize + gap + tp.width;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: markAngle,
          alignment: const Alignment(0.19, -0.81), // the hanger's hook
          child: VangyoMark(size: markSize, color: color),
        ),
        if (showName) ...[
          const SizedBox(width: gap),
          Opacity(
            opacity: nameOpacity.clamp(0.0, 1.0),
            child: Text('VANGYO', style: textStyle.copyWith(color: color)),
          ),
        ],
      ],
    );
  }
}
