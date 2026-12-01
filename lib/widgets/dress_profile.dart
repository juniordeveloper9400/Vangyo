import 'dart:math' as math;
import 'dart:typed_data';

/// The shape of a dress photo, row by row: how far left and right the dress
/// reaches and its average colour. The 3D try-on builds the dress from this.
class DressProfile {
  const DressProfile({
    required this.imgW,
    required this.imgH,
    required this.top,
    required this.bottom,
    required this.centerX,
    required this.left,
    required this.right,
    required this.colors,
    required this.waistT,
  });

  static const int rows = 48;

  /// The photo's size in pixels.
  final double imgW;
  final double imgH;

  /// First and last pixel row that has dress in it.
  final double top;
  final double bottom;

  /// The middle of the neckline, in pixels.
  final double centerX;

  /// For each of the [rows] rows (top to bottom): the left and right edge of
  /// the dress, in pixels, and its average colour (ARGB).
  final List<double> left;
  final List<double> right;
  final List<int> colors;

  /// Where the narrowest part (the waist) is, 0 at the top and 1 at the hem.
  final double waistT;

  double get height => bottom - top;

  /// Pixel row of row [i] (0..rows-1).
  double yOf(int i) => top + (i + 0.5) / rows * height;

  double halfWidth(int i) => (right[i] - left[i]) / 2;
  double middle(int i) => (right[i] + left[i]) / 2;

  /// Reads the profile from raw RGBA pixels. Null if the photo is empty.
  static DressProfile? read(Uint8List rgba, int w, int h, double centerX) {
    int alpha(int x, int y) => rgba[(y * w + x) * 4 + 3];

    var top = 0;
    while (top < h && !_rowHas(rgba, w, top)) {
      top++;
    }
    var bottom = h - 1;
    while (bottom > top && !_rowHas(rgba, w, bottom)) {
      bottom--;
    }
    if (bottom - top < 40) return null;
    final span = (bottom - top + 1).toDouble();

    final left = List<double>.filled(rows, 0);
    final right = List<double>.filled(rows, 0);
    final colors = List<int>.filled(rows, 0xFF808080);
    var prevL = centerX;
    var prevR = centerX;
    for (var i = 0; i < rows; i++) {
      final y0 = (top + i / rows * span).floor();
      final y1 = math.max(y0 + 1, (top + (i + 1) / rows * span).floor());
      var l = w;
      var r = -1;
      var sr = 0, sg = 0, sb = 0, n = 0;
      for (var y = y0; y < math.min(y1, h); y++) {
        for (var x = 0; x < w; x++) {
          if (alpha(x, y) > 128) {
            if (x < l) l = x;
            if (x > r) r = x;
            final o = (y * w + x) * 4;
            sr += rgba[o];
            sg += rgba[o + 1];
            sb += rgba[o + 2];
            n++;
          }
        }
      }
      if (r < 0) {
        left[i] = prevL;
        right[i] = prevR;
      } else {
        left[i] = l.toDouble();
        right[i] = r.toDouble();
        prevL = left[i];
        prevR = right[i];
      }
      if (n > 0) {
        colors[i] =
            0xFF000000 | ((sr ~/ n) << 16) | ((sg ~/ n) << 8) | (sb ~/ n);
      } else if (i > 0) {
        colors[i] = colors[i - 1];
      }
    }

    // Smooth the edges a little so the 3D surface is not jagged.
    List<double> smooth(List<double> a) => [
      for (var i = 0; i < a.length; i++)
        (a[math.max(0, i - 1)] + a[i] * 2 + a[math.min(a.length - 1, i + 1)]) /
            4,
    ];
    final sl = smooth(left);
    final sr2 = smooth(right);

    // The waist: the narrowest row in the upper half of the dress.
    var waist = 0.3;
    var narrow = double.infinity;
    for (var i = (rows * 0.15).round(); i < (rows * 0.5).round(); i++) {
      final wd = sr2[i] - sl[i];
      if (wd < narrow) {
        narrow = wd;
        waist = (i + 0.5) / rows;
      }
    }

    return DressProfile(
      imgW: w.toDouble(),
      imgH: h.toDouble(),
      top: top.toDouble(),
      bottom: bottom.toDouble(),
      centerX: centerX,
      left: sl,
      right: sr2,
      colors: colors,
      waistT: waist,
    );
  }

  static bool _rowHas(Uint8List rgba, int w, int y) {
    for (var x = 0; x < w; x++) {
      if (rgba[(y * w + x) * 4 + 3] > 128) return true;
    }
    return false;
  }
}
