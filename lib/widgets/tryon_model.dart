import 'dart:math' as math;
import 'dart:typed_data';

import '../data/fit.dart';
import '../data/products.dart';
import 'dress_profile.dart';

/// The 3D scene for the try-on: a body built from the shopper's height, weight
/// and skin tone, and the dress built from its photo, at the chosen size.
///
/// Everything is plain triangle meshes made of elliptical rings (like a lathe),
/// so it needs no 3D library and works the same on every phone and browser.
/// Units are centimetres; y is up from the floor, z points at the viewer.

/// One horizontal slice of a shape: an ellipse centred on ([cx], [cz]).
class Ring {
  const Ring(this.y, this.cx, this.cz, this.rx, this.rz);
  final double y;
  final double cx;
  final double cz;
  final double rx;
  final double rz;
}

enum PartKind {
  leg,
  armUpper,
  armLower,
  torso,
  head,
  face,
  dressBack,
  dressFront,
}

/// A triangle mesh. Vertex k of ring i is at index i * (segs + 1) + k.
class Mesh {
  Mesh({
    required this.kind,
    required this.side,
    required this.segs,
    required this.rings,
    required this.pos,
    required this.nrm,
    required this.colors,
    required this.indices,
    this.tex,
  });

  final PartKind kind;

  /// -1 / +1 for the left / right limb, 0 for the rest.
  final int side;
  final int segs;
  final int rings;
  final Float32List pos; // x y z per vertex
  final Float32List nrm; // x y z per vertex
  final Int32List colors; // base ARGB per vertex
  final Uint16List indices;

  /// Texture coordinates, for the dress front (pixels of the dress photo) and
  /// the face (0..1 across the selfie).
  final Float32List? tex;

  int get vertexCount => rings * (segs + 1);
}

const int _kSegs = 28;
const int kHairArgb = 0xFF2A1B14;

/// Builds a mesh from rings (bottom to top) over the arc [t0]..[t1] of each
/// ring (0 = facing the viewer, +pi/2 = the right-hand side).
Mesh lathe(
  PartKind kind,
  List<Ring> rings, {
  int side = 0,
  double t0 = 0,
  double t1 = 2 * math.pi,
  int segs = _kSegs,
  int Function(int ring, double theta)? colorOf,
  int baseColor = 0xFFFFFFFF,
  List<double>? texX, // per ring: photo x of the ring's middle
  List<double>? texHalf, // per ring: photo half-width
  List<double>? texY, // per ring: photo y
  double? growth,
}) {
  final n = rings.length;
  final cols = segs + 1;
  final pos = Float32List(n * cols * 3);
  final nrm = Float32List(n * cols * 3);
  final colors = Int32List(n * cols);
  final tex = texX == null ? null : Float32List(n * cols * 2);

  for (var i = 0; i < n; i++) {
    final r = rings[i];
    final lo = rings[math.max(0, i - 1)];
    final hi = rings[math.min(n - 1, i + 1)];
    final dy = hi.y - lo.y;
    final drx = dy.abs() < 1e-6 ? 0.0 : (hi.rx - lo.rx) / dy;
    final drz = dy.abs() < 1e-6 ? 0.0 : (hi.rz - lo.rz) / dy;
    final g = growth ?? 1.0;
    for (var k = 0; k < cols; k++) {
      final th = t0 + (t1 - t0) * k / segs;
      final s = math.sin(th);
      final c = math.cos(th);
      final o = (i * cols + k) * 3;
      pos[o] = r.cx + r.rx * g * s;
      pos[o + 1] = r.y;
      pos[o + 2] = r.cz + r.rz * g * c;

      // The surface normal of an ellipse that also widens or narrows with y.
      var nx = s / r.rx;
      var nz = c / r.rz;
      var ny = -(drx * s * s / r.rx + drz * c * c / r.rz);
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      nx /= len;
      ny /= len;
      nz /= len;
      nrm[o] = nx;
      nrm[o + 1] = ny;
      nrm[o + 2] = nz;

      colors[i * cols + k] = colorOf?.call(i, th) ?? baseColor;
      if (tex != null) {
        final to = (i * cols + k) * 2;
        tex[to] = texX![i] + s * texHalf![i];
        tex[to + 1] = texY![i];
      }
    }
  }

  final idx = <int>[];
  for (var i = 0; i < n - 1; i++) {
    for (var k = 0; k < segs; k++) {
      final a = i * cols + k;
      final b = a + 1;
      final c = a + cols;
      final d = c + 1;
      idx.addAll([a, b, c, b, d, c]);
    }
  }
  return Mesh(
    kind: kind,
    side: side,
    segs: segs,
    rings: n,
    pos: pos,
    nrm: nrm,
    colors: colors,
    indices: Uint16List.fromList(idx),
    tex: tex,
  );
}

/// The ellipse that has circumference [c] and depth/width ratio [k], as the
/// half-width.
double _rxOf(double c, double k) => c / (2 * math.pi * math.sqrt((1 + k * k) / 2));

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// The body: its size at every height, and the meshes.
class BodyShape {
  BodyShape(this.b) {
    final h = b.height;
    final sc = h / 162;
    shHalf = 0.113 * h;
    final hipC = b.hip;
    final waistC = b.waist;
    final bustC = b.bust;
    hipRx = _rxOf(hipC, 0.72);

    Ring t(double yf, double c, double k) {
      final rx = _rxOf(c, k);
      return Ring(yf * h, 0, 0, rx, rx * k);
    }

    torso = [
      t(0.470, hipC * 0.90, 0.70),
      t(0.500, hipC * 0.98, 0.72),
      t(0.525, hipC, 0.72),
      t(0.575, _lerp(hipC, waistC, 0.55), 0.71),
      t(0.620, waistC, 0.70),
      t(0.670, _lerp(waistC, bustC, 0.6), 0.74),
      t(0.715, bustC, 0.80),
      t(0.755, bustC * 0.95, 0.74),
      Ring(0.780 * h, 0, 0, shHalf * 0.99, 9.0 * sc),
      Ring(0.795 * h, 0, 0, shHalf * 0.95, 8.2 * sc),
      Ring(0.806 * h, 0, 0, shHalf * 0.70, 7.4 * sc),
      Ring(0.816 * h, 0, 0, shHalf * 0.40, 6.6 * sc),
      Ring(0.826 * h, 0, 0.6, 6.0 * sc, 5.8 * sc),
      Ring(0.840 * h, 0, 1.0, 5.3 * sc, 5.2 * sc),
      Ring(0.868 * h, 0, 1.2, 5.0 * sc, 5.0 * sc),
    ];

    // Legs (the right leg; the left is its mirror).
    rThigh = 0.095 * hipC;
    final rt = rThigh;
    double lx(double f) => rt * _lerp(0.97, 0.78, f);
    legRight = [
      Ring(0, lx(1) * 0.95, 5, 3.8, 10),
      Ring(0.020 * h, lx(1) * 0.96, 4, 3.9, 8.4),
      Ring(0.045 * h, lx(0.95), 0.4, 0.36 * rt, 0.36 * rt),
      Ring(0.120 * h, lx(0.8), 0, 0.50 * rt, 0.50 * rt),
      Ring(0.200 * h, lx(0.55), -0.4, 0.62 * rt, 0.64 * rt),
      Ring(0.285 * h, lx(0.35), 0, 0.60 * rt, 0.60 * rt),
      Ring(0.380 * h, lx(0.15), 0, 0.88 * rt, 0.90 * rt),
      Ring(0.480 * h, lx(0), 0, 1.0 * rt, 1.0 * rt),
    ];

    // Arms hang from the shoulders, a little away from the body.
    final aR = 0.047 * bustC;
    final sx = shHalf - 0.8;
    final wristX = hipRx + 2.8;
    armUpperRight = [
      Ring(0.620 * h, sx + 0.6, 0, aR * 0.78, aR * 0.78),
      Ring(0.700 * h, sx + 0.2, 0, aR * 0.92, aR * 0.92),
      Ring(0.795 * h, sx, 0, aR * 1.05, aR * 1.05),
    ];
    armLowerRight = [
      Ring(0.395 * h, wristX + 0.6, 0.5, aR * 0.30, aR * 0.40),
      Ring(0.430 * h, wristX + 0.4, 0.5, aR * 0.50, aR * 0.62),
      Ring(0.470 * h, wristX, 0, aR * 0.46, aR * 0.46),
      Ring(0.540 * h, _lerp(wristX, sx + 0.6, 0.45), 0, aR * 0.60, aR * 0.60),
      Ring(0.620 * h, sx + 0.6, 0, aR * 0.78, aR * 0.78),
    ];
  }

  final BodyEstimate b;
  late final double shHalf;
  late final double hipRx;
  late final double rThigh;
  late final List<Ring> torso;
  late final List<Ring> legRight;
  late final List<Ring> armUpperRight;
  late final List<Ring> armLowerRight;

  double _at(List<Ring> rs, double y, double Function(Ring) f) {
    if (y <= rs.first.y) return f(rs.first);
    for (var i = 1; i < rs.length; i++) {
      if (y <= rs[i].y) {
        final t = (y - rs[i - 1].y) / (rs[i].y - rs[i - 1].y);
        return _lerp(f(rs[i - 1]), f(rs[i]), t);
      }
    }
    return f(rs.last);
  }

  /// How far the body reaches sideways (half-width) at height [y].
  double rxAt(double y) {
    if (y >= torso.first.y) return _at(torso, y, (r) => r.rx);
    return _at(legRight, y, (r) => r.cx.abs() + r.rx);
  }

  /// How far the body reaches front-to-back (half-depth) at height [y].
  double rzAt(double y) {
    if (y >= torso.first.y) return _at(torso, y, (r) => r.rz);
    return _at(legRight, y, (r) => r.rz.abs() + r.cz.abs() * 0.5);
  }

  List<Mesh> meshes({required int skin, required bool selfie}) {
    final h = b.height;
    final out = <Mesh>[];
    Ring mirror(Ring r) => Ring(r.y, -r.cx, r.cz, r.rx, r.rz);

    for (final s in [1, -1]) {
      List<Ring> m(List<Ring> l) => s == 1 ? l : l.map(mirror).toList();
      out.add(lathe(PartKind.leg, m(legRight), side: s, baseColor: skin));
      out.add(
        lathe(PartKind.armUpper, m(armUpperRight), side: s, baseColor: skin),
      );
      out.add(
        lathe(PartKind.armLower, m(armLowerRight), side: s, baseColor: skin),
      );
    }
    out.add(lathe(PartKind.torso, torso, baseColor: skin));

    // The head: an ellipsoid with hair on the top and back.
    final sc = h / 162;
    final y0 = 0.934 * h;
    final ry = 0.066 * h;
    final rxH = 0.050 * h;
    final rzH = 0.056 * h;
    final ts = [for (var i = 0; i <= 16; i++) -0.92 + 1.92 * i / 16];
    final head = [
      for (final t in ts)
        Ring(
          y0 + ry * t,
          0,
          0.8 * sc,
          math.max(0.6, rxH * math.sqrt(math.max(0, 1 - t * t))),
          math.max(0.6, rzH * math.sqrt(math.max(0, 1 - t * t))),
        ),
    ];
    out.add(
      lathe(
        PartKind.head,
        head,
        colorOf: (i, th) {
          final t = ts[i];
          // The hairline sits high on the forehead and low at the back.
          final line = _lerp(-0.5, 0.42, (math.cos(th) + 1) / 2);
          return t > line ? kHairArgb : skin;
        },
      ),
    );
    if (selfie) {
      // The face: the selfie stretched over the front of the head.
      final ft = [for (var i = 0; i <= 12; i++) -0.80 + 1.55 * i / 12];
      final face = [
        for (final t in ft)
          Ring(
            y0 + ry * t,
            0,
            0.8 * sc,
            math.max(0.6, rxH * math.sqrt(math.max(0, 1 - t * t))),
            math.max(0.6, rzH * math.sqrt(math.max(0, 1 - t * t))),
          ),
      ];
      out.add(
        lathe(
          PartKind.face,
          face,
          t0: -1.0,
          t1: 1.0,
          growth: 1.012,
          texX: [for (final _ in ft) 0.5],
          texHalf: [for (final _ in ft) 0.30],
          texY: [for (final t in ft) 0.46 - t * 0.34],
        ),
      );
    }
    return out;
  }
}

/// A dress, made at a size, with the numbers needed to label it.
class DressModel {
  DressModel(this.back, this.front, this.hemY);
  final Mesh back;
  final Mesh front;
  final double hemY;
}

/// How much of the photo's width is the body (the rest is sleeves hanging at
/// the sides), per cut.
double _torsoShare(Silhouette s) => switch (s) {
  Silhouette.shirt => 0.66,
  Silhouette.tiered => 0.84,
  _ => 1.0,
};

/// Builds the dress shell from its photo's [prof] at [size] on [shape].
DressModel buildDress(
  Product p,
  String size,
  BodyShape shape,
  DressProfile prof,
) {
  final b = shape.b;
  final g = garmentOf(p);
  const rows = DressProfile.rows;
  // A shirt's photo starts at its collar tips, a few cm above the shoulder.
  final lift = p.shape == Silhouette.shirt ? 4.0 : 0.0;
  final yTop = 0.818 * b.height + lift;
  final hem = 0.818 * b.height - g.length;
  final yWaist = 0.620 * b.height;
  final tw = prof.waistT;

  // Line the dress's waist up with the body's, unless that would twist it.
  final target = yTop - yWaist;
  final linear = tw * (yTop - hem);
  final warp = (target - linear).abs() < 0.12 * (yTop - hem);
  double yOf(double t) {
    if (!warp) return yTop - t * (yTop - hem);
    return t < tw
        ? yTop - (t / tw) * target
        : yWaist - ((t - tw) / (1 - tw)) * (yWaist - hem);
  }

  // Sideways scale: the dress's waist is as wide as the chart says for [size].
  final wi = (tw * rows - 0.5).round().clamp(0, rows - 1);
  final waistHalfPx = prof.halfWidth(wi) * _torsoShare(p.shape);
  final waistC = garmentCirc(p, size, 'WAIST');
  final kx = _rxOf(waistC, 0.72) / math.max(8.0, waistHalfPx);

  // Rings from the hem up: row 47 first. Extra rings cap the top and hem.
  final order = <int>[rows - 1, for (var i = rows - 1; i >= 0; i--) i, 0];
  final rings = <Ring>[];
  final texX = <double>[];
  final texHalf = <double>[];
  final texY = <double>[];
  final colors = <int>[];
  for (var n = 0; n < order.length; n++) {
    final i = order[n];
    final t = n == 0
        ? 1.0
        : (n == order.length - 1 ? 0.0 : (i + 0.5) / rows);
    final y = yOf(t);
    final half = prof.halfWidth(i) * kx;
    final bodyRx = shape.rxAt(y) + 0.7;
    final bodyRz = shape.rzAt(y) + 0.7;
    final rx = math.max(half, bodyRx);
    final k = 0.72 + 0.12 * ((half - 18) / 14).clamp(0.0, 1.0);
    // Above the hips, wide parts of the photo are sleeves, not a round body:
    // keep the dress as shallow as the body there.
    final f = ((y - 0.50 * b.height) / (0.12 * b.height)).clamp(0.0, 1.0);
    final round = rx * k;
    final rz = math.max(
      _lerp(round, math.min(round, bodyRz + 4), f),
      bodyRz,
    );
    rings.add(Ring(y, (prof.middle(i) - prof.centerX) * kx, 0, rx, rz));
    texX.add(prof.middle(i));
    texHalf.add(prof.halfWidth(i));
    texY.add(n == 0 ? prof.bottom : (n == order.length - 1 ? prof.top : prof.yOf(i)));
    colors.add(prof.colors[i]);
  }

  final back = lathe(
    PartKind.dressBack,
    rings,
    t0: math.pi / 2,
    t1: 3 * math.pi / 2,
    colorOf: (i, th) => colors[i],
  );
  final front = lathe(
    PartKind.dressFront,
    rings,
    t0: -math.pi / 2,
    t1: math.pi / 2,
    texX: texX,
    texHalf: texHalf,
    texY: texY,
  );
  return DressModel(back, front, hem);
}
