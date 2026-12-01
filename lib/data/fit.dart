import 'dart:math' as math;

import 'products.dart';

/// Everything about "how will this dress fit me": an estimate of the body from
/// height and weight, a size chart, and how each size sits on that body.
///
/// The size chart and the garment lengths below are GENERIC PLACEHOLDERS. When a
/// shop gives its own chart, put it in [kSizeChart] / [garmentOf].

/// Skin tones the shopper can pick for the body in the fit preview.
class SkinTone {
  const SkinTone(this.name, this.argb);
  final String name;
  final int argb;
}

const List<SkinTone> kSkinTones = [
  SkinTone('Fair', 0xFFF6DCCB),
  SkinTone('Light', 0xFFEBC4A4),
  SkinTone('Wheatish', 0xFFD9A57E),
  SkinTone('Medium', 0xFFC08A5E),
  SkinTone('Tan', 0xFFA06F47),
  SkinTone('Brown', 0xFF80522F),
  SkinTone('Deep', 0xFF5F3A21),
  SkinTone('Espresso', 0xFF3F2616),
];

/// Body measurements (cm) each size is made for.
class SizeRow {
  const SizeRow(this.bust, this.waist, this.hip);
  final double bust;
  final double waist;
  final double hip;
}

const Map<String, SizeRow> kSizeChart = {
  'XS': SizeRow(80, 62, 86),
  'S': SizeRow(84, 66, 90),
  'M': SizeRow(88, 70, 94),
  'L': SizeRow(94, 76, 100),
  'XL': SizeRow(100, 82, 106),
};

/// A body, estimated from height and weight. These are estimates, not a tape
/// measure: real bodies differ, and the screen says so.
class BodyEstimate {
  const BodyEstimate({
    required this.height,
    required this.weight,
    required this.bust,
    required this.waist,
    required this.hip,
  });

  /// cm and kg.
  final double height;
  final double weight;

  /// Circumferences, cm.
  final double bust;
  final double waist;
  final double hip;

  double get bmi => weight / math.pow(height / 100, 2);

  /// A typical body, shown until the shopper adds their own details.
  static final BodyEstimate sample = BodyEstimate.from(162, 56);

  factory BodyEstimate.from(double heightCm, double weightKg) {
    final h = heightCm.clamp(120.0, 210.0);
    final w = weightKg.clamp(30.0, 180.0);
    final bmi = w / math.pow(h / 100, 2);
    // At a BMI of 21 the proportions are bust 0.535h, waist 0.42h, hip 0.57h;
    // every extra BMI point adds a little to each.
    final d = bmi - 21;
    return BodyEstimate(
      height: h,
      weight: w,
      bust: 0.535 * h + 2.4 * d,
      waist: 0.42 * h + 2.8 * d,
      hip: 0.57 * h + 2.2 * d,
    );
  }
}

/// How a dress is cut: how much room it has over the body, and how far it
/// stretches. All in cm.
class Garment {
  const Garment({
    required this.bustEase,
    required this.waistEase,
    required this.hipEase,
    required this.stretch,
    required this.length,
  });

  final double bustEase;
  final double waistEase;
  final double hipEase;

  /// How much the fabric gives (knits, stretch crepe).
  final double stretch;

  /// From the top of the shoulder to the hem.
  final double length;
}

/// The cut of each dress (from its silhouette) and its length (from its type).
Garment garmentOf(Product p) {
  final (bust, waist, hip, stretch) = switch (p.shape) {
    Silhouette.slip => (6.0, 8.0, 10.0, 0.0),
    Silhouette.wrap => (6.0, 6.0, 16.0, 0.0),
    Silhouette.skater => (4.0, 2.0, 24.0, 4.0),
    Silhouette.tiered => (10.0, 10.0, 28.0, 0.0),
    Silhouette.bodycon => (-4.0, -4.0, -2.0, 6.0),
    Silhouette.shirt => (10.0, 14.0, 14.0, 0.0),
    Silhouette.aline => (5.0, 4.0, 22.0, 0.0),
    Silhouette.sundress => (2.0, 3.0, 24.0, 0.0),
    Silhouette.babydoll => (12.0, 14.0, 30.0, 0.0),
    Silhouette.pleated => (6.0, 6.0, 24.0, 0.0),
  };
  final length = switch (p.type) {
    DressType.mini => 82.0,
    DressType.midi => 112.0,
    DressType.maxi => 128.0,
    DressType.bodycon => 108.0,
    DressType.shirt => 80.0,
  };
  return Garment(
    bustEase: bust,
    waistEase: waist,
    hipEase: hip,
    stretch: stretch,
    length: length,
  );
}

enum FitLevel {
  tooTight('TOO TIGHT'),
  snug('SNUG'),
  perfect('PERFECT'),
  relaxed('RELAXED'),
  loose('LOOSE');

  const FitLevel(this.label);
  final String label;

  /// Wearable without squeezing.
  bool get comfortable => index >= snug.index;
}

/// How one area (bust, waist or hip) sits.
class AreaFit {
  const AreaFit(this.area, this.bodyCm, this.garmentCm, this.level);

  final String area;
  final double bodyCm;
  final double garmentCm;
  final FitLevel level;

  /// Room in cm (negative: the dress is smaller than the body).
  double get room => garmentCm - bodyCm;
}

/// Where the hem falls on the body.
class HemInfo {
  const HemInfo(this.heightCm, this.description);

  /// Height of the hem above the floor, cm (negative: it trails).
  final double heightCm;
  final String description;
}

class FitResult {
  const FitResult({
    required this.size,
    required this.areas,
    required this.hem,
    required this.headline,
  });

  final String size;
  final List<AreaFit> areas;
  final HemInfo hem;

  /// e.g. "Size M should fit you well."
  final String headline;

  bool get comfortable => areas.every((a) => a.level.comfortable);
}

/// How much the garment measures at [size], in cm round the body.
double garmentCirc(Product p, String size, String area) {
  final row = kSizeChart[size] ?? kSizeChart['M']!;
  final g = garmentOf(p);
  return switch (area) {
    'BUST' => row.bust + g.bustEase,
    'WAIST' => row.waist + g.waistEase,
    _ => row.hip + g.hipEase,
  };
}

FitLevel _level(double room, double stretch) {
  final d = room + stretch;
  if (d < -1) return FitLevel.tooTight;
  if (d < 1.5) return FitLevel.snug;
  if (d < 8) return FitLevel.perfect;
  if (d < 14) return FitLevel.relaxed;
  return FitLevel.loose;
}

List<AreaFit> _areas(Product p, String size, BodyEstimate b) {
  final g = garmentOf(p);
  AreaFit one(String name, double body) {
    final c = garmentCirc(p, size, name);
    return AreaFit(name, body, c, _level(c - body, g.stretch));
  }

  return [one('BUST', b.bust), one('WAIST', b.waist), one('HIP', b.hip)];
}

/// The size to suggest: the smallest that is not tight and not squeezing,
/// else the smallest that is merely snug, else the biggest the dress comes in.
String recommendSize(Product p, BodyEstimate b) {
  final sizes = p.sizes;
  for (final s in sizes) {
    if (_areas(p, s, b).every((a) => a.level.index >= FitLevel.perfect.index)) {
      return s;
    }
  }
  for (final s in sizes) {
    if (_areas(p, s, b).every((a) => a.level.comfortable)) return s;
  }
  return sizes.last;
}

HemInfo hemOf(Product p, BodyEstimate b) {
  final g = garmentOf(p);
  final h = b.height;
  final hem = 0.818 * h - g.length; // the shoulder is 0.818 of the height
  final f = hem / h;
  final String d;
  if (hem < 0) {
    d = 'touches the floor and may trail by ${(-hem).round()} cm';
  } else if (f < 0.07) {
    d = 'falls at your ankle';
  } else if (f < 0.17) {
    d = 'falls between your calf and ankle';
  } else if (f < 0.265) {
    d = 'falls below your knee (midi)';
  } else if (f < 0.305) {
    d = 'falls at your knee';
  } else if (f < 0.37) {
    d = 'falls above your knee';
  } else {
    d = 'is short: it ends high on your thigh';
  }
  return HemInfo(hem, d);
}

FitResult evaluateFit(Product p, String size, BodyEstimate b) {
  final areas = _areas(p, size, b);
  final hem = hemOf(p, b);
  final tight = areas.where((a) => a.level == FitLevel.tooTight).toList();
  final loose = areas.where((a) => a.level == FitLevel.loose).toList();
  final String headline;
  if (tight.isNotEmpty) {
    final names = tight.map((a) => a.area.toLowerCase()).join(' and ');
    final bigger = _nextSize(p, size);
    headline =
        'Size $size will be tight at your $names.'
        '${bigger != null ? ' Try size $bigger.' : ' This is the biggest size.'}';
  } else if (loose.isNotEmpty) {
    final names = loose.map((a) => a.area.toLowerCase()).join(' and ');
    final smaller = _prevSize(p, size);
    headline =
        'Size $size will be loose at your $names.'
        '${smaller != null ? ' Size $smaller will sit closer.' : ''}';
  } else if (areas.every((a) => a.level.index >= FitLevel.perfect.index)) {
    headline = 'Size $size should fit you well.';
  } else {
    headline = 'Size $size will be close-fitting, but you can wear it.';
  }
  return FitResult(size: size, areas: areas, hem: hem, headline: headline);
}

String? _nextSize(Product p, String size) {
  final i = p.sizes.indexOf(size);
  return i >= 0 && i + 1 < p.sizes.length ? p.sizes[i + 1] : null;
}

String? _prevSize(Product p, String size) {
  final i = p.sizes.indexOf(size);
  return i > 0 ? p.sizes[i - 1] : null;
}
