import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../data/products.dart';
import '../theme.dart';
import 'dress_profile.dart';
import 'hanger.dart';

/// Geometry of one dress silhouette, in the painter's 200-wide space.
class _Shape {
  const _Shape(
    this.path, {
    required this.hemL,
    required this.hemR,
    required this.hemY,
    required this.hemCtrl,
    this.waistY,
    this.waistL = 0,
    this.waistR = 0,
  });

  final Path path;
  final double hemL, hemR, hemY, hemCtrl;
  final double? waistY;
  final double waistL, waistR;
}

/// Draws a dress (optionally on a hanger with a ring) in a 200-wide
/// coordinate space, scaled to whatever size it is given.
class DressPainter extends CustomPainter {
  const DressPainter(this.product, {this.hanger = true});

  final Product product;
  final bool hanger;

  /// Visible area (in dress coordinates) with and without the hanger.
  static const Rect hangerBox = Rect.fromLTWH(0, -30, 200, 350);
  static const Rect plainBox = Rect.fromLTWH(0, 10, 200, 300);

  /// Aspect ratio (width / height) of a [DressView].
  static double aspect(bool hanger) => hanger ? 200 / 350 : 200 / 300;

  /// Where the hanger's ring sits, as a fraction of the dress width,
  /// measured from the top. The rope and the swing pivot use this.
  static const double ringY = 0.08;

  // ───────── silhouettes ─────────

  static final Map<Silhouette, _Shape> _shapes = {
    Silhouette.slip: _Shape(
      Path()
        ..moveTo(72, 18)
        ..lineTo(80, 18)
        ..lineTo(86, 54)
        ..quadraticBezierTo(100, 84, 114, 54)
        ..lineTo(120, 18)
        ..lineTo(128, 18)
        ..lineTo(130, 60)
        ..lineTo(128, 100)
        ..lineTo(136, 150)
        ..lineTo(152, 296)
        ..quadraticBezierTo(100, 308, 48, 296)
        ..lineTo(64, 150)
        ..lineTo(72, 100)
        ..lineTo(70, 60)
        ..close(),
      hemL: 48,
      hemR: 152,
      hemY: 296,
      hemCtrl: 308,
    ),
    Silhouette.wrap: _Shape(
      Path()
        ..moveTo(72, 22)
        ..lineTo(100, 78)
        ..lineTo(128, 22)
        ..lineTo(150, 34)
        ..lineTo(160, 66)
        ..lineTo(136, 74)
        ..lineTo(132, 112)
        ..lineTo(168, 282)
        ..quadraticBezierTo(100, 294, 32, 282)
        ..lineTo(68, 112)
        ..lineTo(64, 74)
        ..lineTo(40, 66)
        ..lineTo(50, 34)
        ..close(),
      hemL: 32,
      hemR: 168,
      hemY: 282,
      hemCtrl: 294,
      waistY: 112,
      waistL: 68,
      waistR: 132,
    ),
    Silhouette.skater: _Shape(
      Path()
        ..moveTo(72, 22)
        ..quadraticBezierTo(100, 44, 128, 22)
        ..lineTo(138, 32)
        ..lineTo(132, 66)
        ..lineTo(128, 100)
        ..lineTo(174, 196)
        ..quadraticBezierTo(100, 210, 26, 196)
        ..lineTo(72, 100)
        ..lineTo(68, 66)
        ..lineTo(62, 32)
        ..close(),
      hemL: 26,
      hemR: 174,
      hemY: 196,
      hemCtrl: 210,
      waistY: 100,
      waistL: 72,
      waistR: 128,
    ),
    Silhouette.tiered: _Shape(
      Path()
        ..moveTo(72, 22)
        ..quadraticBezierTo(100, 44, 128, 22)
        ..lineTo(140, 32)
        ..lineTo(134, 68)
        ..lineTo(132, 112)
        ..lineTo(158, 170)
        ..lineTo(170, 230)
        ..lineTo(184, 296)
        ..quadraticBezierTo(100, 310, 16, 296)
        ..lineTo(30, 230)
        ..lineTo(42, 170)
        ..lineTo(68, 112)
        ..lineTo(66, 68)
        ..lineTo(60, 32)
        ..close(),
      hemL: 16,
      hemR: 184,
      hemY: 296,
      hemCtrl: 310,
      waistY: 112,
      waistL: 68,
      waistR: 132,
    ),
    Silhouette.bodycon: _Shape(
      Path()
        ..moveTo(70, 22)
        ..lineTo(84, 22)
        ..lineTo(86, 48)
        ..lineTo(114, 48)
        ..lineTo(116, 22)
        ..lineTo(130, 22)
        ..lineTo(132, 70)
        ..lineTo(124, 112)
        ..lineTo(132, 160)
        ..lineTo(136, 240)
        ..quadraticBezierTo(100, 252, 64, 240)
        ..lineTo(68, 160)
        ..lineTo(76, 112)
        ..lineTo(68, 70)
        ..close(),
      hemL: 64,
      hemR: 136,
      hemY: 240,
      hemCtrl: 252,
    ),
    Silhouette.shirt: _Shape(
      Path()
        ..moveTo(78, 22)
        ..quadraticBezierTo(100, 36, 122, 22)
        ..lineTo(148, 32)
        ..lineTo(176, 170)
        ..lineTo(158, 174)
        ..lineTo(136, 78)
        ..lineTo(134, 112)
        ..lineTo(156, 290)
        ..quadraticBezierTo(100, 302, 44, 290)
        ..lineTo(66, 112)
        ..lineTo(64, 78)
        ..lineTo(42, 174)
        ..lineTo(24, 170)
        ..lineTo(52, 32)
        ..close(),
      hemL: 44,
      hemR: 156,
      hemY: 290,
      hemCtrl: 302,
      waistY: 112,
      waistL: 66,
      waistR: 134,
    ),
    Silhouette.aline: _Shape(
      Path()
        ..moveTo(72, 22)
        ..quadraticBezierTo(100, 46, 128, 22)
        ..lineTo(142, 32)
        ..lineTo(134, 68)
        ..lineTo(132, 112)
        ..lineTo(172, 270)
        ..quadraticBezierTo(100, 282, 28, 270)
        ..lineTo(68, 112)
        ..lineTo(66, 68)
        ..lineTo(58, 32)
        ..close(),
      hemL: 28,
      hemR: 172,
      hemY: 270,
      hemCtrl: 282,
      waistY: 112,
      waistL: 68,
      waistR: 132,
    ),
    Silhouette.sundress: _Shape(
      Path()
        ..moveTo(72, 18)
        ..lineTo(80, 18)
        ..lineTo(84, 56)
        ..quadraticBezierTo(100, 68, 116, 56)
        ..lineTo(120, 18)
        ..lineTo(128, 18)
        ..lineTo(130, 68)
        ..lineTo(126, 108)
        ..lineTo(162, 252)
        ..quadraticBezierTo(100, 264, 38, 252)
        ..lineTo(74, 108)
        ..lineTo(70, 68)
        ..close(),
      hemL: 38,
      hemR: 162,
      hemY: 252,
      hemCtrl: 264,
      waistY: 108,
      waistL: 74,
      waistR: 126,
    ),
    Silhouette.babydoll: _Shape(
      Path()
        ..moveTo(76, 22)
        ..quadraticBezierTo(100, 40, 124, 22)
        ..lineTo(150, 28)
        ..quadraticBezierTo(170, 46, 146, 68)
        ..lineTo(134, 62)
        ..lineTo(132, 88)
        ..lineTo(170, 218)
        ..quadraticBezierTo(100, 230, 30, 218)
        ..lineTo(68, 88)
        ..lineTo(66, 62)
        ..lineTo(54, 68)
        ..quadraticBezierTo(30, 46, 50, 28)
        ..close(),
      hemL: 30,
      hemR: 170,
      hemY: 218,
      hemCtrl: 230,
      waistY: 88,
      waistL: 68,
      waistR: 132,
    ),
    Silhouette.pleated: _Shape(
      Path()
        ..moveTo(72, 22)
        ..quadraticBezierTo(100, 46, 128, 22)
        ..lineTo(142, 32)
        ..lineTo(134, 68)
        ..lineTo(132, 112)
        ..lineTo(174, 276)
        ..quadraticBezierTo(100, 288, 26, 276)
        ..lineTo(68, 112)
        ..lineTo(66, 68)
        ..lineTo(58, 32)
        ..close(),
      hemL: 26,
      hemR: 174,
      hemY: 276,
      hemCtrl: 288,
      waistY: 112,
      waistL: 68,
      waistR: 132,
    ),
  };

  // ───────── painting ─────────

  @override
  void paint(Canvas canvas, Size size) {
    final box = hanger ? hangerBox : plainBox;
    final white = product.tone == Tone.white;
    final fill = white ? kWhite : const Color(0xFF0D0D0D);
    final ink = white ? kBlack : kWhite;
    final shape = _shapes[product.shape]!;

    canvas.save();
    canvas.scale(size.width / box.width);
    canvas.translate(0, -box.top);

    if (hanger) paintHangerUnits(canvas, part: HangerPart.back);

    // Body.
    canvas.drawPath(shape.path, Paint()..color = fill);

    // Print, clipped to the dress.
    canvas.save();
    canvas.clipPath(shape.path);
    _paintPattern(canvas, product.pattern, ink, fill);
    canvas.restore();

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = ink;
    canvas.drawPath(shape.path, stroke);

    // Fine detail lines.
    final fine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = ink.withValues(alpha: 0.8);

    if (shape.waistY != null) {
      canvas.drawLine(
        Offset(shape.waistL, shape.waistY!),
        Offset(shape.waistR, shape.waistY!),
        fine,
      );
    }
    _paintDetails(canvas, product.shape, ink, fine);

    // Hem stitch.
    _dashed(
      canvas,
      Path()
        ..moveTo(shape.hemL + 4, shape.hemY - 8)
        ..quadraticBezierTo(
          100,
          shape.hemCtrl - 8,
          shape.hemR - 4,
          shape.hemY - 8,
        ),
      fine,
      3,
      4,
    );

    if (hanger) paintHangerUnits(canvas, part: HangerPart.front);
    canvas.restore();
  }

  /// Paints just the hanger, in a canvas of the given size (hanger layout).
  static void paintHanger(
    Canvas canvas,
    Size size, {
    Rect? dress,
    HangerFit fit = HangerFit.standard,
  }) => paintVangyoHanger(canvas, size, dress: dress, fit: fit);

  /// Shape-specific extras: buttons, ties, tiers, collars…
  static void _paintDetails(Canvas c, Silhouette s, Color ink, Paint fine) {
    switch (s) {
      case Silhouette.wrap:
        c.drawPath(
          Path()
            ..moveTo(100, 78)
            ..lineTo(120, 112)
            ..quadraticBezierTo(96, 200, 74, 286),
          fine,
        );
        c.drawCircle(const Offset(120, 112), 3, fine);
        c.drawLine(const Offset(120, 112), const Offset(106, 126), fine);
        c.drawLine(const Offset(120, 112), const Offset(136, 128), fine);
      case Silhouette.tiered:
        c.drawPath(
          Path()
            ..moveTo(42, 170)
            ..quadraticBezierTo(100, 180, 158, 170),
          fine,
        );
        c.drawPath(
          Path()
            ..moveTo(30, 230)
            ..quadraticBezierTo(100, 242, 170, 230),
          fine,
        );
      case Silhouette.shirt:
        c.drawLine(const Offset(80, 24), const Offset(100, 54), fine);
        c.drawLine(const Offset(120, 24), const Offset(100, 54), fine);
        c.drawLine(const Offset(100, 54), const Offset(100, 296), fine);
        final dot = Paint()..color = ink;
        for (var i = 0; i < 7; i++) {
          c.drawCircle(Offset(100, 72 + i * 32.0), 1.9, dot);
        }
        c.drawRect(const Rect.fromLTWH(94, 107, 12, 10), fine);
        c.drawLine(const Offset(28, 154), const Offset(46, 158), fine);
        c.drawLine(const Offset(172, 154), const Offset(154, 158), fine);
      case Silhouette.babydoll:
        c.drawLine(const Offset(68, 62), const Offset(132, 62), fine);
      case Silhouette.sundress:
        c.drawPath(
          Path()
            ..moveTo(84, 56)
            ..lineTo(88, 108)
            ..moveTo(116, 56)
            ..lineTo(112, 108),
          fine,
        );
      case Silhouette.slip:
      case Silhouette.skater:
      case Silhouette.bodycon:
      case Silhouette.aline:
      case Silhouette.pleated:
        break;
    }
  }

  static void _paintPattern(Canvas c, Pattern p, Color ink, Color bg) {
    final fill = Paint()..color = ink;
    switch (p) {
      case Pattern.plain:
      case Pattern.placket:
        break;
      case Pattern.sheen:
        final sheen = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = ink.withValues(alpha: 0.28);
        c.drawPath(
          Path()
            ..moveTo(86, 120)
            ..quadraticBezierTo(96, 200, 82, 286),
          sheen,
        );
        c.drawPath(
          Path()
            ..moveTo(116, 140)
            ..quadraticBezierTo(126, 210, 134, 286),
          sheen,
        );
      case Pattern.dots:
        for (var r = 0; r < 22; r++) {
          for (var col = 0; col < 14; col++) {
            c.drawCircle(
              Offset(6 + col * 16.0 + (r.isOdd ? 8 : 0), 30 + r * 14.0),
              2.4,
              fill,
            );
          }
        }
      case Pattern.stripes:
        for (var y = 22.0; y < 300; y += 14) {
          c.drawRect(Rect.fromLTWH(0, y, 200, 5), fill);
        }
      case Pattern.gingham:
        final band = Paint()..color = ink.withValues(alpha: 0.22);
        for (var x = 0.0; x < 200; x += 16) {
          c.drawRect(Rect.fromLTWH(x, 0, 8, 320), band);
        }
        for (var y = 0.0; y < 320; y += 16) {
          c.drawRect(Rect.fromLTWH(0, y, 200, 8), band);
        }
      case Pattern.bloom:
        final centre = Paint()..color = bg;
        for (var r = 0; r < 15; r++) {
          for (var col = 0; col < 7; col++) {
            final o = Offset(
              14 + col * 30.0 + (r.isOdd ? 15 : 0),
              34 + r * 20.0,
            );
            for (var k = 0; k < 5; k++) {
              final a = k * 2 * math.pi / 5 - math.pi / 2;
              c.drawCircle(
                o + Offset(math.cos(a), math.sin(a)) * 3.6,
                2.5,
                fill,
              );
            }
            c.drawCircle(o, 1.6, centre);
          }
        }
      case Pattern.ribbed:
        final rib = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = ink.withValues(alpha: 0.18);
        for (var y = 24.0; y < 300; y += 6) {
          c.drawLine(Offset(0, y), Offset(200, y), rib);
        }
      case Pattern.pleats:
        final pleat = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = ink.withValues(alpha: 0.5);
        for (var i = 0; i <= 14; i++) {
          final t = i / 14;
          c.drawLine(
            Offset(68 + 64 * t, 112),
            Offset(26 + 148 * t, 282),
            pleat,
          );
        }
    }
  }

  static void _dashed(Canvas c, Path p, Paint paint, double on, double off) {
    for (final m in p.computeMetrics()) {
      for (double d = 0; d < m.length; d += on + off) {
        c.drawPath(m.extractPath(d, math.min(d + on, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DressPainter old) =>
      old.product.id != product.id || old.hanger != hanger;
}

/// Finds real dress photos bundled in `assets/dresses/`. A file named after a
/// product id (`noir-slip.png`, `bloom-wrap.jpg`, …) automatically replaces
/// that product's drawn dress everywhere in the app.
class DressImages {
  DressImages._();

  static const String folder = 'assets/dresses/';
  static const Set<String> _types = {'png', 'jpg', 'jpeg', 'webp'};
  static final Map<String, String> _byId = {};

  static Future<void> load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _byId.clear();
      for (final asset in manifest.listAssets()) {
        if (!asset.startsWith(folder)) continue;
        final file = Uri.decodeComponent(asset.substring(folder.length));
        final dot = file.lastIndexOf('.');
        if (dot <= 0 ||
            !_types.contains(file.substring(dot + 1).toLowerCase())) {
          continue;
        }
        _byId[file.substring(0, dot).toLowerCase()] = asset;
      }
    } catch (_) {
      // No manifest (or no images): everything falls back to the drawn dresses.
    }
  }

  static String? of(Product p) => _byId[p.id];
}

/// Decoded pictures of every dress (the real photo, or the drawing rasterised),
/// used to bend the dress in the wind. Cached for the life of the app.
class DressRaster {
  DressRaster._();

  static final Map<String, ui.Image> _done = {};
  static final Map<String, Future<ui.Image?>> _pending = {};

  static ui.Image? peek(Product p) => _done[p.id];

  // Where each dress's neck and shoulders are, measured from its photo, so the
  // hanger can sit exactly inside it.
  static final Map<String, HangerFit> _fits = {};

  static final Map<String, DressProfile> _profiles = {};

  /// The shape of the dress photo (null until it has loaded, or for dresses
  /// drawn instead of photographed).
  static DressProfile? profileOf(Product p) => _profiles[p.id];

  static HangerFit fitOf(Product p) => _fits[p.id] ?? HangerFit.standard;

  static Future<HangerFit> _measure(ui.Image img) async {
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bd == null) return HangerFit.standard;
    final w = img.width;
    final h = img.height;

    // The first and last opaque pixel of a row, or null if the row is empty.
    (int, int)? span(int y) {
      var l = -1;
      var r = -1;
      for (var x = 0; x < w; x++) {
        if (bd.getUint8((y * w + x) * 4 + 3) > 128) {
          if (l < 0) l = x;
          r = x;
        }
      }
      return l < 0 ? null : (l, r);
    }

    var top = 0;
    while (top < h && span(top) == null) {
      top++;
    }
    var bottom = h - 1;
    while (bottom > top && span(bottom) == null) {
      bottom--;
    }
    final dh = bottom - top;
    if (dh < 40) return HangerFit.standard;

    final neck = span(top + math.max(1, (0.006 * dh).round()));
    final shoulder = span(top + (0.02 * dh).round());
    if (neck == null || shoulder == null) return HangerFit.standard;

    // The neck opening is a bit narrower than the top row of the photo.
    final topRow = span(top + math.max(1, (0.006 * dh).round()))!;

    // A wide-open neck with only thin straps: little of the photo is opaque
    // between the shoulders, so the hanger arms should show there.
    var covered = 0;
    var total = 0;
    final mid = (neck.$1 + neck.$2) ~/ 2;
    final half = (0.12 * w).round();
    for (
      var y = top + (0.03 * dh).round();
      y < top + (0.07 * dh).round();
      y++
    ) {
      for (var x = math.max(0, mid - half); x < math.min(w, mid + half); x++) {
        total++;
        if (bd.getUint8((y * w + x) * 4 + 3) > 128) covered++;
      }
    }
    final open = total > 0 && covered / total < 0.45;

    // The dress's top edge, column by column.
    const columns = 49;
    final edge = <double>[];
    for (var i = 0; i < columns; i++) {
      final x = ((i / (columns - 1)) * (w - 1)).round();
      var row = -1;
      for (var y = 0; y < h && row < 0; y++) {
        if (bd.getUint8((y * w + x) * 4 + 3) > 128) row = y;
      }
      edge.add(row < 0 ? 1.0 : row / h);
    }
    return HangerFit(
      open: open,
      top: edge,
      neckHalf: (0.4 * (topRow.$2 - topRow.$1) / w).clamp(0.05, 0.12),
      neckX: ((neck.$1 + neck.$2) / 2 / w).clamp(0.3, 0.7),
      armHalf: ((open ? 0.47 : 0.42) * (shoulder.$2 - shoulder.$1) / w).clamp(
        0.07,
        0.3,
      ),
    );
  }

  // One shader per dress, shared by every copy on the rail and never disposed.
  // (Disposing a per-widget shader while an earlier frame still drew with it
  // made CanvasKit throw "SkImage was disposed".)
  static final Map<String, ui.ImageShader> _shaders = {};

  static ui.ImageShader? shaderOf(Product p) {
    final img = _done[p.id];
    if (img == null) return null;
    return _shaders[p.id] ??= ui.ImageShader(
      img,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
  }

  static Future<ui.Image?> of(Product p) {
    final hit = _done[p.id];
    if (hit != null) return Future.value(hit);
    return _pending[p.id] ??= _make(p).then((img) {
      if (img != null) _done[p.id] = img;
      return img;
    });
  }

  /// How much of [warmAll] is done, 0 to 1 (the opening screen shows it).
  static final ValueNotifier<double> progress = ValueNotifier<double>(0);

  /// Loads and decodes every dress photo, and measures each one for the
  /// hanger and the 3D try-on. The opening screen waits for this.
  static Future<void> warmAll() async {
    progress.value = 0;
    var done = 0;
    for (final p in kProducts) {
      await of(p);
      done++;
      progress.value = done / kProducts.length;
    }
    progress.value = 1;
  }

  static Future<ui.Image?> _make(Product p) async {
    try {
      final path = DressImages.of(p);
      if (path != null) {
        final data = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
          targetWidth: 640,
        );
        final frame = await codec.getNextFrame();
        codec.dispose();
        final fit = await _measure(frame.image);
        _fits[p.id] = fit;
        // The row-by-row shape of the dress, for the 3D try-on.
        final bd = await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (bd != null) {
          final prof = DressProfile.read(
            bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
            frame.image.width,
            frame.image.height,
            fit.neckX * frame.image.width,
          );
          if (prof != null) _profiles[p.id] = prof;
        }
        return frame.image;
      }
      final rec = ui.PictureRecorder();
      DressPainter(p, hanger: false).paint(Canvas(rec), const Size(480, 720));
      final pic = rec.endRecording();
      final img = await pic.toImage(480, 720);
      pic.dispose();
      return img;
    } catch (_) {
      return null;
    }
  }
}

/// What the wind is doing right now. One instance is shared by every dress on
/// the rail; painters repaint whenever it changes.
class Wind extends ChangeNotifier {
  double time = 0; // seconds
  double sway = 0; // degrees, how far the rail's swing has pushed the hems
  double speed = 0; // px/s, how fast the rail is moving (gust strength)

  void set(double time, double sway, double speed) {
    this.time = time;
    this.sway = sway;
    this.speed = speed;
    notifyListeners();
  }
}

/// A dress, sized by the width available to it. Uses the real photo when one
/// exists for the product, otherwise the drawn dress. Pass [wind] (with
/// [hanger]) to make it hang loose and flow instead of staying rigid.
class DressView extends StatelessWidget {
  const DressView(
    this.product, {
    super.key,
    this.hanger = true,
    this.wind,
    this.light = false,
  });

  final Product product;
  final bool hanger;
  final Wind? wind;

  /// True on a light background: adds a soft shadow so white dresses still
  /// stand out.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final photo = DressImages.of(product);
    final still = photo == null
        ? CustomPaint(
            painter: DressPainter(product, hanger: hanger),
            isComplex: true,
          )
        : _Photo(asset: photo, product: product, hanger: hanger, light: light);

    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: DressPainter.aspect(hanger),
        child: (photo != null && hanger)
            ? _FlowDress(
                product: product,
                wind: wind,
                light: light,
                fallback: still,
              )
            : still,
      ),
    );
  }
}

class _HangerPainter extends CustomPainter {
  const _HangerPainter(this.part);

  final HangerPart part;

  @override
  void paint(Canvas canvas, Size size) =>
      paintVangyoHanger(canvas, size, part: part);

  @override
  bool shouldRepaint(_HangerPainter old) => old.part != part;
}

/// A still photo, hanging from the drawn hanger (the photo covers the arms).
class _Photo extends StatelessWidget {
  const _Photo({
    required this.asset,
    required this.product,
    required this.hanger,
    required this.light,
  });

  final String asset;
  final Product product;
  final bool hanger;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final top = hanger ? c.maxHeight * (52 / 350) : 0.0;
        final bottom = hanger ? c.maxHeight * (10 / 350) : 0.0;
        return Stack(
          children: [
            if (hanger)
              const Positioned.fill(
                child: CustomPaint(painter: _HangerPainter(HangerPart.back)),
              ),
            if (light)
              Positioned(
                left: 0,
                right: 0,
                top: top + 4,
                bottom: bottom - 4,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x4D000000),
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      asset,
                      fit: BoxFit.contain,
                      alignment: Alignment.topCenter,
                      gaplessPlayback: true,
                      cacheWidth: (c.maxWidth * dpr).round().clamp(64, 1600),
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: top,
              bottom: bottom,
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                cacheWidth: (c.maxWidth * dpr).round().clamp(64, 1600),
                semanticLabel: product.name,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            if (hanger)
              const Positioned.fill(
                child: CustomPaint(painter: _HangerPainter(HangerPart.front)),
              ),
          ],
        );
      },
    );
  }
}

/// A dress that bends and billows in the wind. The fabric is drawn as a mesh:
/// the shoulders stay put on the hanger while the skirt swings, ripples and
/// flares more the further it is from the hanger.
class _FlowDress extends StatefulWidget {
  const _FlowDress({
    required this.product,
    required this.wind,
    required this.light,
    required this.fallback,
  });

  final Product product;

  /// null = hanging still (the dresses packed side-on on the rail).
  final Wind? wind;
  final bool light;
  final Widget fallback;

  @override
  State<_FlowDress> createState() => _FlowDressState();
}

class _FlowDressState extends State<_FlowDress> {
  ui.Image? _image;
  ui.ImageShader? _shader;

  @override
  void initState() {
    super.initState();
    _use(DressRaster.peek(widget.product));
    if (_image == null) {
      DressRaster.of(widget.product).then((img) {
        if (mounted && img != null) setState(() => _use(img));
      });
    }
  }

  void _use(ui.Image? img) {
    _image = img;
    _shader = img == null ? null : DressRaster.shaderOf(widget.product);
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null || _shader == null) return widget.fallback;
    return CustomPaint(
      painter: _FlowPainter(
        image: _image!,
        shader: _shader!,
        wind: widget.wind,
        fit: DressRaster.fitOf(widget.product),
        light: widget.light,
        phase: kProducts.indexOf(widget.product) * 1.9,
      ),
      isComplex: true,
    );
  }
}

const int _cols = 6;
const int _rows = 26;
final Uint16List _meshIndices = () {
  final l = <int>[];
  for (var r = 0; r < _rows; r++) {
    for (var c = 0; c < _cols; c++) {
      final a = r * (_cols + 1) + c;
      final b = a + 1;
      final d = a + _cols + 1;
      l.addAll([a, b, d, b, d + 1, d]);
    }
  }
  return Uint16List.fromList(l);
}();

class _FlowPainter extends CustomPainter {
  _FlowPainter({
    required this.image,
    required this.shader,
    required this.wind,
    required this.fit,
    required this.light,
    required this.phase,
  }) : super(repaint: wind);

  final ui.Image image;
  final ui.ImageShader shader;
  final Wind? wind; // null: no wind, the dress hangs still
  final HangerFit fit;
  final bool light;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // Where the dress sits under the hanger (see the 200 x 350 layout).
    final s = size.width / 200;
    final region = Rect.fromLTWH(0, 52 * s, 200 * s, 288 * s);
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final k = math.min(region.width / iw, region.height / ih);
    final w = iw * k;
    final h = ih * k;
    // Slide the dress sideways so its neckline is right under the hook.
    final dest = Rect.fromLTWH(100 * s - fit.neckX * w, region.top, w, h);

    // The hanger's arms go behind the dress, inside its shoulders; the hook and
    // neck block go in front (below), sunk into the neck opening.
    paintVangyoHanger(
      canvas,
      size,
      dress: dest,
      fit: fit,
      part: HangerPart.back,
    );

    final live = wind;
    final t = live?.time ?? 0;
    final gust = live == null ? 0.0 : (live.speed.abs() / 650).clamp(0.0, 1.0);
    final amp = dest.width * (0.011 + 0.05 * gust);
    final shear = live == null
        ? 0.0
        : -live.sway * math.pi / 180 * dest.height * 0.35;
    final cx = dest.center.dx;
    final ph = t * (3.0 + 1.4 * gust) + phase;

    final pos = Float32List((_cols + 1) * (_rows + 1) * 2);
    final tex = Float32List(pos.length);
    var n = 0;
    for (var r = 0; r <= _rows; r++) {
      final v = r / _rows;
      // Shoulders stay on the hanger; the further down, the freer the fabric.
      final e = math.pow(((v - 0.12) / 0.88).clamp(0.0, 1.0), 1.35).toDouble();
      for (var c = 0; c <= _cols; c++) {
        final u = c / _cols;
        final bx = dest.left + u * dest.width;
        final by = dest.top + v * dest.height;

        final wave = live == null
            ? 0.0
            : (math.sin(ph + v * 6 + u * 2.6) +
                      0.5 * math.sin(ph * 0.6 + v * 3.1 - u * 1.8)) *
                  amp *
                  e;
        final billow = live == null
            ? 1.0
            : 1 + math.sin(ph * 0.8 + v * 4 + 1.3) * (0.012 + 0.035 * gust) * e;
        final lift = live == null
            ? 0.0
            : (0.5 + 0.5 * math.sin(ph * 1.1 + u * 5)) * amp * 0.35 * e * v;

        pos[n] = cx + (bx - cx) * billow + shear * e + wave;
        pos[n + 1] = by - lift;
        tex[n] = u * iw;
        tex[n + 1] = v * ih;
        n += 2;
      }
    }

    final verts = ui.Vertices.raw(
      VertexMode.triangles,
      pos,
      textureCoordinates: tex,
      indices: _meshIndices,
    );
    if (light) {
      // A soft shadow, so white dresses still stand out on a white banner.
      canvas.save();
      canvas.translate(0, 4);
      canvas.drawVertices(
        verts,
        BlendMode.srcOver,
        Paint()
          ..shader = shader
          ..colorFilter = const ColorFilter.mode(
            Color(0x4D000000),
            BlendMode.srcIn,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.restore();
    }
    canvas.drawVertices(verts, BlendMode.srcOver, Paint()..shader = shader);
    verts.dispose();

    paintVangyoHanger(
      canvas,
      size,
      dress: dest,
      fit: fit,
      part: HangerPart.front,
    );
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.image != image ||
      old.shader != shader ||
      old.fit != fit ||
      old.light != light ||
      old.phase != phase;
}

/// Rotates [child] around the hanger ring, like a dress swaying on a rail.
class RingSwing extends StatelessWidget {
  const RingSwing({
    super.key,
    required this.width,
    required this.degrees,
    required this.child,
  });

  final double width;
  final double degrees;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform(
      transform: Matrix4.rotationZ(degrees * math.pi / 180),
      alignment: Alignment.topCenter,
      origin: Offset(0, width * DressPainter.ringY),
      child: child,
    );
  }
}

/// A hanging dress that sways and flutters gently by itself in a light breeze.
class SwayingDress extends StatefulWidget {
  const SwayingDress(this.product, {super.key, required this.width});

  final Product product;
  final double width;

  @override
  State<SwayingDress> createState() => _SwayingDressState();
}

class _SwayingDressState extends State<SwayingDress>
    with SingleTickerProviderStateMixin {
  final Wind _wind = Wind();
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final t = elapsed.inMicroseconds / 1e6;
      _wind.set(t, math.sin(t * 2 * math.pi / 4.6) * 1.8, 240);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _wind.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dress = SizedBox(
      width: widget.width,
      child: DressView(widget.product, wind: _wind),
    );
    return AnimatedBuilder(
      animation: _wind,
      child: dress,
      builder: (context, child) => RingSwing(
        width: widget.width,
        degrees: _wind.sway * 0.6,
        child: child!,
      ),
    );
  }
}
