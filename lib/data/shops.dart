/// Every VANGYO shop is in Perinthalmanna, Kerala.
const String kShopCity = 'Perinthalmanna';
const String kShopState = 'Kerala';

/// Opening hours shown with the "call to hold" button (same for every shop).
const String kShopHours = 'Open daily, 10 AM - 9 PM';

/// A boutique that sells dresses on the VANGYO rail.
///
/// NOTE: the names are real; the taglines and years are placeholders —
/// edit them here and they update everywhere (dress window, shop section).
class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.tagline,
    required this.city,
    required this.phone,
    required this.since,
    required this.speciality,
  });

  final String id;
  final String name;
  final String tagline;
  final String city;

  /// The number customers call to hold a dress. PLACEHOLDERS for now
  /// (+91 00000 000NN) - put each shop's real number here.
  final String phone;

  /// The number with only digits and a leading +, for a tel: link.
  String get dial => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  /// e.g. "Perinthalmanna, Kerala"
  String get location => '$city, $kShopState';
  final int since;
  final String speciality;
}

const Shop kVami = Shop(
  id: 'vami',
  name: 'Vami',
  tagline: 'Soft, flowing everyday dresses.',
  city: kShopCity,
  phone: '+91 00000 00001',
  since: 2016,
  speciality: 'Chiffon & flowy midis',
);

const Shop kPoshLounge = Shop(
  id: 'posh-lounge',
  name: 'Posh Lounge',
  tagline: 'Dress up the easy way.',
  city: kShopCity,
  phone: '+91 00000 00002',
  since: 2014,
  speciality: 'Floral & occasion dresses',
);

const Shop kHayashi = Shop(
  id: 'hayashi',
  name: 'Hayashi',
  tagline: 'Clean lines, quiet details.',
  city: kShopCity,
  phone: '+91 00000 00003',
  since: 2019,
  speciality: 'Wrap & tie-waist dresses',
);

const Shop kLadiesPlanet = Shop(
  id: 'ladies-planet',
  name: 'Ladies Planet',
  tagline: 'Everything she needs, one planet.',
  city: kShopCity,
  phone: '+91 00000 00004',
  since: 2011,
  speciality: 'Casual & playful dresses',
);

const Shop kPiekStudio = Shop(
  id: 'piek-studio',
  name: 'Piek Studio',
  tagline: 'Small studio, sharp prints.',
  city: kShopCity,
  phone: '+91 00000 00005',
  since: 2020,
  speciality: 'Stripes & summer dresses',
);

const Shop kEvasWardrobe = Shop(
  id: 'evas-wardrobe',
  name: "Eva's Wardrobe",
  tagline: 'A wardrobe worth opening.',
  city: kShopCity,
  phone: '+91 00000 00006',
  since: 2015,
  speciality: 'Fit-and-flare dresses',
);

const Shop kLeWhite = Shop(
  id: 'le-white',
  name: 'Le White',
  tagline: 'Whites, ivories and nothing loud.',
  city: kShopCity,
  phone: '+91 00000 00007',
  since: 2017,
  speciality: 'White & ivory edit',
);

const Shop kHighFashion = Shop(
  id: 'high-fashion',
  name: 'High Fashion',
  tagline: 'Runway ideas, real-life fits.',
  city: kShopCity,
  phone: '+91 00000 00008',
  since: 2010,
  speciality: 'Bodycon & evening wear',
);

const Shop kYolik = Shop(
  id: 'yolik',
  name: 'Yolik R&B Fashion',
  tagline: 'Dots, beats and bold cuts.',
  city: kShopCity,
  phone: '+91 00000 00009',
  since: 2018,
  speciality: 'Prints & polka',
);

const Shop kMina = Shop(
  id: 'mina',
  name: 'Mina Designer Boutique',
  tagline: 'Designed by hand, made in small runs.',
  city: kShopCity,
  phone: '+91 00000 00010',
  since: 2013,
  speciality: 'Designer shirts & tunics',
);

const Shop kInaq = Shop(
  id: 'inaq',
  name: 'Inaq',
  tagline: 'New on the rail soon.',
  city: kShopCity,
  phone: '+91 00000 00011',
  since: 2022,
  speciality: 'Contemporary dresses',
);

const List<Shop> kShops = [
  kVami,
  kPoshLounge,
  kHayashi,
  kLadiesPlanet,
  kPiekStudio,
  kEvasWardrobe,
  kLeWhite,
  kHighFashion,
  kYolik,
  kMina,
  kInaq,
];
