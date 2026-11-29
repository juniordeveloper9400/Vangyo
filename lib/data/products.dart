import 'shops.dart';

/// [colour] is for real photos in colours other than black or white.
enum Tone { white, black, colour }

/// The cut of a dress. Only used to draw a stand-in when a product has no photo.
enum Silhouette { slip, wrap, skater, tiered, bodycon, shirt, aline, sundress, babydoll, pleated }

/// The pattern of the stand-in drawing (see [Silhouette]).
enum Pattern { plain, sheen, bloom, dots, ribbed, placket, stripes, gingham, pleats }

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
    this.colourName,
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

  /// Shown instead of "White"/"Black" when set.
  final String? colourName;

  /// e.g. VG-03: what you tell the shop when you call to hold the dress.
  String get styleNo => 'VG-${(kProducts.indexOf(this) + 1).toString().padLeft(2, '0')}';

  String get toneLabel => colourName ?? (tone == Tone.white ? 'White' : 'Black');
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
    note: 'A floaty chiffon midi with puff sleeves, a cinched waist and a big satin bow. Fully lined.',
    shop: kVami,
    fabric: 'Chiffon, fully lined',
    fit: 'Relaxed, cinched waist',
  ),
  Product(
    id: 'pink-floral',
    name: 'Pink Floral',
    price: 2199,
    tone: Tone.colour,
    colourName: 'Pink floral',
    shape: Silhouette.babydoll,
    pattern: Pattern.bloom,
    note: 'A romantic floral midi with puff sleeves, a covered-buckle belt and a full swishy skirt.',
    shop: kPoshLounge,
    fabric: 'Floral crepe, lined',
    fit: 'Fit-and-flare, belted',
  ),
  Product(
    id: 'bloom-wrap',
    name: 'Bloom Wrap',
    price: 2299,
    tone: Tone.colour,
    colourName: 'Cream floral',
    shape: Silhouette.wrap,
    pattern: Pattern.bloom,
    note: 'A true wrap dress in a soft cream floral, with flutter sleeves, a tie waist and a ruffled hem.',
    shop: kHayashi,
    fabric: 'Soft viscose',
    fit: 'True wrap, tie waist',
  ),
  Product(
    id: 'gingham-doll',
    name: 'Gingham Doll',
    price: 1799,
    tone: Tone.colour,
    colourName: 'Blue gingham',
    shape: Silhouette.babydoll,
    pattern: Pattern.gingham,
    note: 'A tiered babydoll dress with puffed sleeves, a square neckline and a classic blue gingham check.',
    shop: kLadiesPlanet,
    fabric: 'Cotton gingham',
    fit: 'Loose babydoll, tiered',
  ),
  Product(
    id: 'pearl-maxi',
    name: 'Pearl Maxi',
    price: 2799,
    tone: Tone.white,
    colourName: 'Ivory',
    shape: Silhouette.tiered,
    pattern: Pattern.plain,
    note: 'A floor-length ivory maxi with balloon sleeves, a tie waist and tiers of soft, lightweight crepe.',
    shop: kLeWhite,
    fabric: 'Lightweight crepe',
    fit: 'Relaxed, floor length',
  ),
  Product(
    id: 'stripe-sundress',
    name: 'Stripe Sundress',
    price: 1499,
    tone: Tone.colour,
    colourName: 'Blue stripe',
    shape: Silhouette.sundress,
    pattern: Pattern.stripes,
    note: 'A sweetheart sundress with thin straps, a fitted bodice and a full skirt in crisp blue-and-white stripes.',
    shop: kPiekStudio,
    fabric: 'Cotton poplin',
    fit: 'Fitted bodice, full skirt',
  ),
  Product(
    id: 'midnight-skater',
    name: 'Midnight Skater',
    price: 1699,
    tone: Tone.colour,
    colourName: 'Navy polka',
    shape: Silhouette.skater,
    pattern: Pattern.dots,
    note: 'A fit-and-flare mini in midnight navy with white polka dots, short sleeves and a full circle skirt.',
    shop: kEvasWardrobe,
    fabric: 'Stretch crepe',
    fit: 'Fit-and-flare, circle skirt',
  ),
  Product(
    id: 'polka-midi',
    name: 'Polka Midi',
    price: 1999,
    tone: Tone.colour,
    colourName: 'Navy polka',
    shape: Silhouette.aline,
    pattern: Pattern.dots,
    note: 'A navy midi with bold white polka dots, puff sleeves and a pretty tie waist.',
    shop: kYolik,
    fabric: 'Crepe, lined',
    fit: 'A-line, tie waist',
  ),
  Product(
    id: 'onyx-bodycon',
    name: 'Onyx Bodycon',
    price: 1899,
    tone: Tone.black,
    shape: Silhouette.bodycon,
    pattern: Pattern.ribbed,
    note: 'A ribbed stretch knit with a square neckline and short sleeves. Hugs the curves, never digs in.',
    shop: kHighFashion,
    fabric: 'Ribbed stretch knit',
    fit: 'Body-skimming',
  ),
  Product(
    id: 'blanc-shirt',
    name: 'Belted Blouse',
    price: 1299,
    tone: Tone.white,
    shape: Silhouette.shirt,
    pattern: Pattern.placket,
    note: 'A crisp white cotton shirt with a pointed collar, cuffed sleeves and a wide belt. Wear it long as a tunic.',
    shop: kMina,
    fabric: 'Crisp cotton',
    fit: 'Shirt dress, belted',
  ),
];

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
