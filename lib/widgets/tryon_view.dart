import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/fit.dart';
import '../data/products.dart';
import '../theme.dart';
import 'common.dart';
import 'dress.dart';
import 'tryon_model.dart';

/// The shopper's body, wearing the dress, in 3D. Drag to turn it round, or use
/// the FRONT / SIDE / BACK buttons. The coloured-by-fit labels are in black and
/// white, like the rest of the app.
class TryOnView extends StatefulWidget {
  const TryOnView({
    super.key,
    required this.product,
    required this.size,
    required this.body,
    required this.skin,
    required this.fit,
    this.selfie,
    this.sample = false,
    this.initialAngle = 0,
  });

  final Product product;
  final String size;
  final BodyEstimate body;

  /// Index into [kSkinTones].
  final int skin;
  final FitResult fit;

  /// The selfie as PNG bytes, shown as the face.
  final Uint8List? selfie;

  /// True while the body is only a typical one (the shopper has not entered
  /// their own height and weight yet).
  final bool sample;

  /// How far round it starts, in radians (0 = from the front).
  final double initialAngle;

  @override
  State<TryOnView> createState() => _TryOnViewState();
}

class _TryOnViewState extends State<TryOnView>
    with SingleTickerProviderStateMixin {
  late final ValueNotifier<double> _angle = ValueNotifier(widget.initialAngle);
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  Animation<double>? _turnTween;

  List<Mesh> _body = const [];
  DressModel? _dress;
  BodyShape? _shape;
  ui.Image? _dressImage;
  ui.ImageShader? _dressShader;
  ui.Image? _face;
  ui.ImageShader? _faceShader;
  Uint8List? _faceFor;

  @override
  void initState() {
    super.initState();
    _turn.addListener(() {
      if (_turnTween != null) _angle.value = _turnTween!.value;
    });
    _load();
  }

  @override
  void didUpdateWidget(TryOnView old) {
    super.didUpdateWidget(old);
    if (old.product.id != widget.product.id) {
      _dress = null;
      _dressImage = null;
      _dressShader = null;
    }
    final changed =
        old.product.id != widget.product.id ||
        old.size != widget.size ||
        old.skin != widget.skin ||
        old.body.height != widget.body.height ||
        old.body.weight != widget.body.weight ||
        !identical(old.selfie, widget.selfie);
    if (changed) _load();
  }

  @override
  void dispose() {
    _turn.dispose();
    _angle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = widget.product;
    if (_dressImage == null || _dressImage != DressRaster.peek(p)) {
      final img = await DressRaster.of(p);
      if (!mounted || p.id != widget.product.id) return;
      _dressImage = img;
      _dressShader = DressRaster.shaderOf(p);
    }
    final bytes = widget.selfie;
    if (!identical(bytes, _faceFor)) {
      _faceFor = bytes;
      _face = null;
      _faceShader = null;
      if (bytes != null) {
        try {
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          codec.dispose();
          if (!mounted || !identical(bytes, widget.selfie)) return;
          _face = frame.image;
          _faceShader = ui.ImageShader(
            frame.image,
            TileMode.clamp,
            TileMode.clamp,
            // texture coordinates are 0..1 across the selfie
            Matrix4.diagonal3Values(
              1 / frame.image.width,
              1 / frame.image.height,
              1,
            ).storage,
            filterQuality: FilterQuality.medium,
          );
        } catch (_) {
          _face = null;
        }
      }
    }
    _rebuild();
  }

  void _rebuild() {
    if (!mounted) return;
    final shape = BodyShape(widget.body);
    final skin = kSkinTones[widget.skin.clamp(0, kSkinTones.length - 1)].argb;
    final prof = DressRaster.profileOf(widget.product);
    setState(() {
      _shape = shape;
      _body = shape.meshes(skin: skin, selfie: _face != null);
      _dress = prof == null
          ? null
          : buildDress(widget.product, widget.size, shape, prof);
    });
  }

  void _goTo(double target) {
    // Turn the short way round.
    var from = _angle.value % (2 * math.pi);
    if (from < 0) from += 2 * math.pi;
    var to = target % (2 * math.pi);
    if (to - from > math.pi) to -= 2 * math.pi;
    if (from - to > math.pi) to += 2 * math.pi;
    _turnTween = Tween(begin: from, end: to).animate(
      CurvedAnimation(parent: _turn, curve: Curves.easeInOutCubic),
    );
    _turn
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _turn.stop(),
              onHorizontalDragUpdate: (d) => _angle.value += d.delta.dx * 0.011,
              child: Semantics(
                label:
                    '3D view of ${widget.product.name} in size ${widget.size} on your body. Drag to turn.',
                image: true,
                child: ClipRect(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _TryOnPainter(
                      angle: _angle,
                      body: _body,
                      dress: _dress,
                      dressShader: _dressShader,
                      dressImage: _dressImage,
                      faceShader: _faceShader,
                      shape: _shape,
                      fit: widget.fit,
                      sample: widget.sample,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: [
              for (final (label, a) in const [
                ('Front', 0.0),
                ('Side', math.pi / 2),
                ('Back', math.pi),
              ]) ...[
                Expanded(child: _ViewButton(label, () => _goTo(a))),
                const SizedBox(width: 8),
              ],
              Expanded(
                flex: 2,
                child: Text(
                  'DRAG TO TURN',
                  textAlign: TextAlign.right,
                  style: mono(size: 10, color: kMute, spacing: 0.1),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ViewButton extends StatelessWidget {
  const _ViewButton(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: 'Show the $label view',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? kBlack : kWhite,
          border: Border.all(color: kBlack),
        ),
        child: Text(
          label.toUpperCase(),
          style: mono(
            size: 11,
            weight: FontWeight.w700,
            color: active ? kWhite : kBlack,
          ),
        ),
      ),
    );
  }
}

// ───────── The painter ─────────

class _TryOnPainter extends CustomPainter {
  _TryOnPainter({
    required this.angle,
    required this.body,
    required this.dress,
    required this.dressShader,
    required this.dressImage,
    required this.faceShader,
    required this.shape,
    required this.fit,
    required this.sample,
  }) : super(repaint: angle);

  final ValueNotifier<double> angle;
  final List<Mesh> body;
  final DressModel? dress;
  final ui.ImageShader? dressShader;
  final ui.Image? dressImage;
  final ui.ImageShader? faceShader;
  final BodyShape? shape;
  final FitResult fit;
  final bool sample;

  // The light comes from the viewer's upper left.
  static const double _lx = -0.33;
  static const double _ly = 0.42;
  static const double _lz = 0.84;

  @override
  void paint(Canvas canvas, Size size) {
    final sh = shape;
    if (sh == null) return;
    final b = sh.b;
    final phi = angle.value;
    final cosP = math.cos(phi);
    final sinP = math.sin(phi);

    final floor = size.height - 22;
    final s = (floor - 22) / 196; // pixels per cm: 196 cm fits the screen
    final ox = size.width * 0.47;

    _ruler(canvas, size, floor, s);
    // The floor and the shadow under the feet.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(ox, floor + 2), width: 74 * s, height: 11 * s),
      Paint()
        ..color = const Color(0x24000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Which arms are in front of, or behind, the body from here.
    double armDepth(Mesh m) => -m.side * sh.shHalf * sinP;
    bool near(Mesh m) => armDepth(m) > 5;
    bool far(Mesh m) => armDepth(m) < -5;

    final legs = body.where((m) => m.kind == PartKind.leg).toList()
      ..sort(
        (a, c) => (-a.side * sinP).compareTo(-c.side * sinP),
      );
    final arms = body
        .where((m) => m.kind == PartKind.armUpper || m.kind == PartKind.armLower)
        .toList();
    final trunk = body.where(
      (m) =>
          m.kind == PartKind.torso ||
          m.kind == PartKind.head ||
          m.kind == PartKind.face,
    );

    final order = <Mesh>[
      ...legs,
      ...arms.where(far),
      ...arms.where((m) => !far(m) && !near(m)),
      ...trunk,
      ...arms.where((m) => near(m) && m.kind == PartKind.armUpper),
      if (dress != null) dress!.back,
      if (dress != null) dress!.front,
      ...arms.where((m) => near(m) && m.kind == PartKind.armLower),
    ];

    for (final m in order) {
      _drawMesh(canvas, m, ox, floor, s, cosP, sinP);
    }

    _labels(canvas, size, ox, floor, s, sh);

    if (dress == null) {
      _note(canvas, size, 'LOADING THE DRESS…');
    }
    if (sample) {
      _note(canvas, size, 'SAMPLE BODY · ADD YOUR HEIGHT AND WEIGHT', top: true);
    }
    // The shopper's height, above the head.
    _text(
      canvas,
      '${b.height.round()} CM',
      Offset(ox, floor - (b.height + 5) * s),
      centered: true,
      size: 10,
      weight: FontWeight.w700,
    );
  }

  void _drawMesh(
    Canvas canvas,
    Mesh m,
    double ox,
    double floor,
    double s,
    double cosP,
    double sinP,
  ) {
    final n = m.vertexCount;
    final scr = Float32List(n * 2);
    final cols = Int32List(n);
    final nzs = Float32List(n);
    final isDress = m.kind == PartKind.dressFront;
    final isFace = m.kind == PartKind.face;
    if (isDress && dressShader == null) return;
    if (isFace && faceShader == null) return;
    final textured = isDress || isFace;

    for (var v = 0; v < n; v++) {
      final o = v * 3;
      final x = m.pos[o];
      final y = m.pos[o + 1];
      final z = m.pos[o + 2];
      scr[v * 2] = ox + (x * cosP + z * sinP) * s;
      scr[v * 2 + 1] = floor - y * s;

      final nx = m.nrm[o] * cosP + m.nrm[o + 2] * sinP;
      final nz = -m.nrm[o] * sinP + m.nrm[o + 2] * cosP;
      final ny = m.nrm[o + 1];
      nzs[v] = nz;
      final d = (nx * _lx + ny * _ly + nz * _lz).clamp(0.0, 1.0);
      final light = 0.50 + 0.50 * d;
      if (textured) {
        final g = (light * 255).round();
        cols[v] = 0xFF000000 | (g << 16) | (g << 8) | g;
      } else {
        final c = m.colors[v];
        final r = (((c >> 16) & 0xFF) * light).round();
        final g = (((c >> 8) & 0xFF) * light).round();
        final bl = ((c & 0xFF) * light).round();
        cols[v] = 0xFF000000 | (r << 16) | (g << 8) | bl;
      }
    }

    // Only the triangles that face the viewer.
    final idx = <int>[];
    final src = m.indices;
    for (var t = 0; t < src.length; t += 3) {
      final a = src[t];
      final b = src[t + 1];
      final c = src[t + 2];
      if (nzs[a] + nzs[b] + nzs[c] > -0.3) idx.addAll([a, b, c]);
    }
    if (idx.isEmpty) return;

    final verts = ui.Vertices.raw(
      ui.VertexMode.triangles,
      scr,
      colors: cols,
      textureCoordinates: textured ? m.tex : null,
      indices: Uint16List.fromList(idx),
    );
    final paint = Paint();
    if (textured) {
      paint.shader = isDress ? dressShader : faceShader;
      canvas.drawVertices(verts, BlendMode.modulate, paint);
    } else {
      canvas.drawVertices(verts, BlendMode.srcOver, paint);
    }
    verts.dispose();
  }

  void _ruler(Canvas canvas, Size size, double floor, double s) {
    final line = Paint()
      ..color = const Color(0xFF9A9A9A)
      ..strokeWidth = 1;
    for (var cm = 0; cm <= 200; cm += 10) {
      final y = floor - cm * s;
      final long = cm % 50 == 0;
      canvas.drawLine(Offset(10, y), Offset(long ? 24 : 17, y), line);
      if (long && cm > 0) {
        _text(canvas, '$cm', Offset(28, y - 6), size: 9, color: kDim);
      }
    }
    canvas.drawLine(
      Offset(10, floor),
      Offset(size.width - 10, floor),
      Paint()
        ..color = const Color(0xFFD6D6D6)
        ..strokeWidth = 1,
    );
  }

  /// BUST / WAIST / HIP on the right, the hem on the left.
  void _labels(
    Canvas canvas,
    Size size,
    double ox,
    double floor,
    double s,
    BodyShape sh,
  ) {
    final h = sh.b.height;
    final ys = {'BUST': 0.715 * h, 'WAIST': 0.620 * h, 'HIP': 0.525 * h};
    for (final a in fit.areas) {
      final y = floor - ys[a.area]! * s;
      final x0 = ox + (sh.rxAt(ys[a.area]!) + 6) * s * 1.35;
      final x1 = size.width - 12;
      final dark = a.level == FitLevel.tooTight;
      canvas.drawLine(
        Offset(x0.clamp(0, x1 - 60), y),
        Offset(x1 - 78, y),
        Paint()
          ..color = dark ? kBlack : const Color(0xFF9A9A9A)
          ..strokeWidth = dark ? 1.5 : 1,
      );
      _tag(
        canvas,
        '${a.area} ${a.level.label}',
        Offset(x1, y),
        right: true,
        filled: a.level == FitLevel.tooTight || a.level == FitLevel.loose,
      );
    }
    final d = dress;
    if (d != null) {
      final hy = floor - d.hemY * s;
      canvas.drawLine(
        Offset(34, hy),
        Offset(ox - 70 * s * 0.45, hy),
        Paint()
          ..color = const Color(0xFF9A9A9A)
          ..strokeWidth = 1,
      );
      _tag(canvas, 'HEM', Offset(34, hy - 9), right: false, filled: false);
    }
  }

  void _tag(
    Canvas canvas,
    String text,
    Offset at, {
    required bool right,
    required bool filled,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: mono(
          size: 9,
          weight: FontWeight.w700,
          spacing: 0.06,
          color: filled ? kWhite : kBlack,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width + 10;
    final r = Rect.fromLTWH(
      right ? at.dx - w : at.dx,
      at.dy - 9,
      w,
      18,
    );
    canvas.drawRect(r, Paint()..color = filled ? kBlack : kWhite);
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = kBlack,
    );
    tp.paint(canvas, Offset(r.left + 5, r.top + (18 - tp.height) / 2));
  }

  void _note(Canvas canvas, Size size, String text, {bool top = false}) {
    _text(
      canvas,
      text,
      Offset(size.width / 2, top ? 10 : size.height / 2),
      centered: true,
      size: 10,
      color: kMute,
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    bool centered = false,
    double size = 10,
    Color color = kBlack,
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: mono(size: size, color: color, weight: weight, spacing: 0.08),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centered ? at - Offset(tp.width / 2, 0) : at);
  }

  @override
  bool shouldRepaint(_TryOnPainter old) =>
      old.body != body ||
      old.dress != dress ||
      old.dressShader != dressShader ||
      old.faceShader != faceShader ||
      old.fit != fit ||
      old.sample != sample ||
      old.shape != shape;
}
