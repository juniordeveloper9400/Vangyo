import 'package:flutter/painting.dart' show Color;

import 'shops.dart';

/// [colour] is for real photos in colours other than black or white.
enum Tone { white, black, colour }

/// How long / what kind of dress it is.
enum DressType {
  mini('Mini'),
  midi('Midi'),
  maxi('Maxi'),
  bodycon('Bodycon'),
  shirt('Shirt & tunic');

  const DressType(this.label);
  final String label;
}

/// The cut of a dress. Only used to draw a stand-in when a product has no photo.
enum Silhouette {
  slip,
  wrap,
  skater,
  tiered,
  bodycon,
  shirt,
  aline,
  sundress,
  babydoll,
  pleated,
}

/// The pattern of the stand-in drawing (see [Silhouette]).
enum Pattern {
  plain,
  sheen,
  bloom,
  dots,
  ribbed,
  placket,
  stripes,
  gingham,
  pleats,
}

/// One colour a dress comes in (a swatch in the dress window).
class DressColour {
  const DressColour(this.name, this.color);
  final String name;
  final Color color;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.tone,
    required this.shape,
    required this.pattern,
    required this.note,
    required this.shop,
    required this.fabric,
    required this.fit,
    required this.colours,
    required this.type,
    this.sizes = kSizes,
    this.colourName,
    this.mrp,
    this.trend,
  });

  /// Also the photo's file name: `assets/dresses/` + id + `.png`, `.jpg` or `.webp`.
  final String id;
  final String name;

  /// Price in rupees, inclusive of GST.
  final int price;
  final Tone tone;
  final Silhouette shape;
  final Pattern pattern;
  final String note;

  /// The boutique that sells it, its fabric and its fit (shown in the dress window).
  final Shop shop;
  final String fabric;
  final String fit;

  /// Colours the shop has. The FIRST is the one in the photo.
  /// PLACEHOLDERS - edit with what each shop really stocks.
  final List<DressColour> colours;

  /// Mini, midi, maxi... used by the filter.
  final DressType type;

  /// The sizes the shop has in stock.
  final List<String> sizes;

  /// Shown instead of "White"/"Black" when set.
  final String? colourName;

  /// The price before the offer, in rupees. Set it and the dress is on offer
  /// ([price] is then the offer price). PLACEHOLDER - edit with the shops' real offers.
  final int? mrp;

  /// 1 = the most-picked dress this week. Set it and the dress is trending.
  /// PLACEHOLDER - edit with what is really selling.
  final int? trend;

  bool get onOffer => mrp != null && mrp! > price;

  /// Whole-number percentage off, e.g. 25.
  int get offerPercent => onOffer ? ((mrp! - price) * 100 / mrp!).round() : 0;

  /// Rupees saved.
  int get saving => onOffer ? mrp! - price : 0;

  bool get trending => trend != null;

  /// e.g. VG-03: what you tell the shop when you call to hold the dress.
  String get styleNo =>
      'VG-${(kProducts.indexOf(this) + 1).toString().padLeft(2, '0')}';

  String get toneLabel =>
      colourName ?? (tone == Tone.white ? 'White' : 'Black');
}

const List<String> kSizes = ['XS', 'S', 'M', 'L', 'XL'];

/// Every dress here has a real photo in assets/dresses/ named after its id.
const List<Product> kProducts = [
  Product(
    id: 'sage-chiffon',
    name: 'Sage Chiffon',
    price: 2499,
    tone: Tone.colour,
    colourName: 'Sage green',
    shape: Silhouette.babydoll,
    pattern: Pattern.plain,
    note:
        'A floaty chiffon midi with puff sleeves, a cinched waist and a big satin bow. Fully lined.',
    shop: kVami,
    fabric: 'Chiffon, fully lined',
    fit: 'Relaxed, cinched waist',
    colours: [
      DressColour('Sage green', Color(0xFF8DAA88)),
      DressColour('Dusty pink', Color(0xFFE3B7B7)),
      DressColour('Ivory', Color(0xFFF1EBDD)),
      DressColour('Black', Color(0xFF111111)),
    ],
    type: DressType.midi,
    trend: 2,
  ),
  Product(
    id: 'pink-floral',
    name: 'Pink Floral',
    price: 2199,
    tone: Tone.colour,
    colourName: 'Pink floral',
    shape: Silhouette.babydoll,
    pattern: Pattern.bloom,
    note:
        'A romantic floral midi with puff sleeves, a covered-buckle belt and a full swishy skirt.',
    shop: kPoshLounge,
    fabric: 'Floral crepe, lined',
    fit: 'Fit-and-flare, belted',
    colours: [
      DressColour('Pink floral', Color(0xFFE8789A)),
      DressColour('Blue floral', Color(0xFF7C9CC8)),
      DressColour('Cream floral', Color(0xFFEFE3CF)),
    ],
    type: DressType.midi,
    mrp: 2799,
    trend: 3,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
  Product(
    id: 'bloom-wrap',
    name: 'Bloom Wrap',
    price: 2299,
    tone: Tone.colour,
    colourName: 'Cream floral',
    shape: Silhouette.wrap,
    pattern: Pattern.bloom,
    note:
        'A true wrap dress in a soft cream floral, with flutter sleeves, a tie waist and a ruffled hem.',
    shop: kHayashi,
    fabric: 'Soft viscose',
    fit: 'True wrap, tie waist',
    colours: [
      DressColour('Cream floral', Color(0xFFEFE3CF)),
      DressColour('Rose floral', Color(0xFFD98BA0)),
      DressColour('Sage floral', Color(0xFFA9BFA2)),
    ],
    type: DressType.midi,
    trend: 1,
  ),
  Product(
    id: 'gingham-doll',
    name: 'Gingham Doll',
    price: 1799,
    tone: Tone.colour,
    colourName: 'Blue gingham',
    shape: Silhouette.babydoll,
    pattern: Pattern.gingham,
    note:
        'A tiered babydoll dress with puffed sleeves, a square neckline and a classic blue gingham check.',
    shop: kLadiesPlanet,
    fabric: 'Cotton gingham',
    fit: 'Loose babydoll, tiered',
    colours: [
      DressColour('Blue gingham', Color(0xFF6F8FC4)),
      DressColour('Black gingham', Color(0xFF222222)),
      DressColour('Red gingham', Color(0xFFC0392B)),
    ],
    type: DressType.mini,
    mrp: 2399,
    sizes: ['XS', 'S', 'M', 'L'],
  ),
  Product(
    id: 'pearl-maxi',
    name: 'Pearl Maxi',
    price: 2799,
    tone: Tone.white,
    colourName: 'Ivory',
    shape: Silhouette.tiered,
    pattern: Pattern.plain,
    note:
        'A floor-length ivory maxi with balloon sleeves, a tie waist and tiers of soft, lightweight crepe.',
    shop: kLeWhite,
    fabric: 'Lightweight crepe',
    fit: 'Relaxed, floor length',
    colours: [
      DressColour('Ivory', Color(0xFFF1EBDD)),
      DressColour('Blush', Color(0xFFEBC9C4)),
      DressColour('Black', Color(0xFF111111)),
    ],
    type: DressType.maxi,
    mrp: 3499,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
  Product(
    id: 'stripe-sundress',
    name: 'Stripe Sundress',
    price: 1499,
    tone: Tone.colour,
    colourName: 'Blue stripe',
    shape: Silhouette.sundress,
    pattern: Pattern.stripes,
    note:
        'A sweetheart sundress with thin straps, a fitted bodice and a full skirt in crisp blue-and-white stripes.',
    shop: kPiekStudio,
    fabric: 'Cotton poplin',
    fit: 'Fitted bodice, full skirt',
    colours: [
      DressColour('Blue stripe', Color(0xFF5B7DB1)),
      DressColour('Black stripe', Color(0xFF222222)),
      DressColour('Red stripe', Color(0xFFC0392B)),
    ],
    type: DressType.midi,
    mrp: 1999,
    trend: 5,
    sizes: ['XS', 'S', 'M', 'L'],
  ),
  Product(
    id: 'midnight-skater',
    name: 'Midnight Skater',
    price: 1699,
    tone: Tone.colour,
    colourName: 'Navy polka',
    shape: Silhouette.skater,
    pattern: Pattern.dots,
    note:
        'A fit-and-flare mini in midnight navy with white polka dots, short sleeves and a full circle skirt.',
    shop: kEvasWardrobe,
    fabric: 'Stretch crepe',
    fit: 'Fit-and-flare, circle skirt',
    colours: [
      DressColour('Navy polka', Color(0xFF1B2547)),
      DressColour('Black polka', Color(0xFF111111)),
      DressColour('Wine polka', Color(0xFF6D1F36)),
    ],
    type: DressType.mini,
    mrp: 2199,
  ),
  Product(
    id: 'polka-midi',
    name: 'Polka Midi',
    price: 1999,
    tone: Tone.colour,
    colourName: 'Navy polka',
    shape: Silhouette.aline,
    pattern: Pattern.dots,
    note:
        'A navy midi with bold white polka dots, puff sleeves and a pretty tie waist.',
    shop: kYolik,
    fabric: 'Crepe, lined',
    fit: 'A-line, tie waist',
    colours: [
      DressColour('Navy polka', Color(0xFF1B2547)),
      DressColour('Black polka', Color(0xFF111111)),
      DressColour('Maroon polka', Color(0xFF7A2230)),
    ],
    type: DressType.midi,
    mrp: 2499,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
  Product(
    id: 'onyx-bodycon',
    name: 'Onyx Bodycon',
    price: 1899,
    tone: Tone.black,
    shape: Silhouette.bodycon,
    pattern: Pattern.ribbed,
    note:
        'A ribbed stretch knit with a square neckline and short sleeves. Hugs the curves, never digs in.',
    shop: kHighFashion,
    fabric: 'Ribbed stretch knit',
    fit: 'Body-skimming',
    colours: [
      DressColour('Black', Color(0xFF111111)),
      DressColour('Wine', Color(0xFF6D1F36)),
      DressColour('Olive', Color(0xFF5E6444)),
    ],
    type: DressType.bodycon,
    trend: 4,
    sizes: ['XS', 'S', 'M', 'L'],
  ),
  Product(
    id: 'blanc-shirt',
    name: 'Belted Blouse',
    price: 1299,
    tone: Tone.white,
    shape: Silhouette.shirt,
    pattern: Pattern.placket,
    note:
        'A crisp white cotton shirt with a pointed collar, cuffed sleeves and a wide belt. Wear it long as a tunic.',
    shop: kMina,
    fabric: 'Crisp cotton',
    fit: 'Shirt dress, belted',
    colours: [
      DressColour('White', Color(0xFFFFFFFF)),
      DressColour('Sky blue', Color(0xFFA9C7E8)),
      DressColour('Black', Color(0xFF111111)),
    ],
    type: DressType.shirt,
    mrp: 1599,
    sizes: ['S', 'M', 'L', 'XL'],
  ),
];

/// The dresses on offer, biggest saving first.
final List<Product> kOffers = [...kProducts.where((p) => p.onOffer)]
  ..sort((a, b) => b.offerPercent.compareTo(a.offerPercent));

/// The trending dresses, number 1 first.
final List<Product> kTrending = [...kProducts.where((p) => p.trending)]
  ..sort((a, b) => a.trend!.compareTo(b.trend!));

/// Dresses to suggest under [p]: the same shop first, then the same kind of
/// dress, then the same colour. Never [p] itself.
List<Product> relatedTo(Product p, {int max = 6}) {
  int score(Product o) =>
      (o.shop.id == p.shop.id ? 4 : 0) +
      (o.type == p.type ? 2 : 0) +
      (o.tone == p.tone ? 1 : 0);
  final others = [
    for (final o in kProducts)
      if (o.id != p.id) o,
  ];
  final ranked = [
    for (var i = 0; i < others.length; i++) (others[i], score(others[i]), i),
  ]..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$3.compareTo(b.$3));
  return [for (final r in ranked.take(max)) r.$1];
}

/// Formats rupees the Indian way: ₹1,299 and ₹1,25,000 (lakh grouping).
String inr(int amount) {
  final digits = amount.abs().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    var head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final parts = <String>[];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) parts.insert(0, head);
    grouped = '${parts.join(',')},$tail';
  }
  return '${amount < 0 ? '-' : ''}₹$grouped';
}
