/// A boutique that sells dresses on the VANGYO rail.
///
/// NOTE: the names are real; the taglines, cities and years are placeholders —
/// edit them here and they update everywhere (dress window, shop section).
class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.tagline,
    required this.city,
    required this.since,
    required this.speciality,
  });

  final String id;
  final String name;
  final String tagline;
  final String city;
  final int since;
  final String speciality;
}

const Shop kVami = Shop(
  id: 'vami',
  name: 'Vami',
  tagline: 'Soft, flowing everyday dresses.',
  city: 'Chennai',
  since: 2016,
  speciality: 'Chiffon & flowy midis',
);

const Shop kPoshLounge = Shop(
  id: 'posh-lounge',
  name: 'Posh Lounge',
  tagline: 'Dress up the easy way.',
  city: 'Mumbai',
  since: 2014,
  speciality: 'Floral & occasion dresses',
);

const Shop kHayashi = Shop(
  id: 'hayashi',
  name: 'Hayashi',
  tagline: 'Clean lines, quiet details.',
  city: 'Bengaluru',
  since: 2019,
  speciality: 'Wrap & tie-waist dresses',
);

const Shop kLadiesPlanet = Shop(
  id: 'ladies-planet',
  name: 'Ladies Planet',
  tagline: 'Everything she needs, one planet.',
  city: 'Hyderabad',
  since: 2011,
  speciality: 'Casual & playful dresses',
);

const Shop kPiekStudio = Shop(
  id: 'piek-studio',
  name: 'Piek Studio',
  tagline: 'Small studio, sharp prints.',
  city: 'Kochi',
  since: 2020,
  speciality: 'Stripes & summer dresses',
);

const Shop kEvasWardrobe = Shop(
  id: 'evas-wardrobe',
  name: "Eva's Wardrobe",
  tagline: 'A wardrobe worth opening.',
  city: 'Goa',
  since: 2015,
  speciality: 'Fit-and-flare dresses',
);

const Shop kLeWhite = Shop(
  id: 'le-white',
  name: 'Le White',
  tagline: 'Whites, ivories and nothing loud.',
  city: 'Jaipur',
  since: 2017,
  speciality: 'White & ivory edit',
);

const Shop kHighFashion = Shop(
  id: 'high-fashion',
  name: 'High Fashion',
  tagline: 'Runway ideas, real-life fits.',
  city: 'Delhi',
  since: 2010,
  speciality: 'Bodycon & evening wear',
);

const Shop kYolik = Shop(
  id: 'yolik',
  name: 'Yolik R&B Fashion',
  tagline: 'Dots, beats and bold cuts.',
  city: 'Pune',
  since: 2018,
  speciality: 'Prints & polka',
);

const Shop kMina = Shop(
  id: 'mina',
  name: 'Mina Designer Boutique',
  tagline: 'Designed by hand, made in small runs.',
  city: 'Kolkata',
  since: 2013,
  speciality: 'Designer shirts & tunics',
);

const Shop kInaq = Shop(
  id: 'inaq',
  name: 'Inaq',
  tagline: 'New on the rail soon.',
  city: 'Ahmedabad',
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
