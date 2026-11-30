import 'products.dart';

/// Price ranges in rupees.
enum PriceBand {
  under1500('Under ₹1,500', 0, 1499),
  mid('₹1,500 – ₹2,000', 1500, 2000),
  over2000('Above ₹2,000', 2001, 1 << 30);

  const PriceBand(this.label, this.min, this.max);
  final String label;
  final int min;
  final int max;

  bool has(int price) => price >= min && price <= max;
}

enum SortBy {
  featured('Featured'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low');

  const SortBy(this.label);
  final String label;
}

/// What the shopper has chosen in the filter panel. Empty sets mean "any".
class DressFilter {
  const DressFilter({
    this.shops = const {},
    this.sizes = const {},
    this.colours = const {},
    this.types = const {},
    this.prices = const {},
    this.sort = SortBy.featured,
  });

  static const DressFilter none = DressFilter();

  final Set<String> shops; // shop ids
  final Set<String> sizes;
  final Set<String> colours; // Product.toneLabel
  final Set<DressType> types;
  final Set<PriceBand> prices;
  final SortBy sort;

  /// How many groups are filtering (sorting does not count).
  int get activeCount =>
      (shops.isEmpty ? 0 : 1) +
      (sizes.isEmpty ? 0 : 1) +
      (colours.isEmpty ? 0 : 1) +
      (types.isEmpty ? 0 : 1) +
      (prices.isEmpty ? 0 : 1);

  bool get isActive => activeCount > 0 || sort != SortBy.featured;

  DressFilter copyWith({
    Set<String>? shops,
    Set<String>? sizes,
    Set<String>? colours,
    Set<DressType>? types,
    Set<PriceBand>? prices,
    SortBy? sort,
  }) => DressFilter(
    shops: shops ?? this.shops,
    sizes: sizes ?? this.sizes,
    colours: colours ?? this.colours,
    types: types ?? this.types,
    prices: prices ?? this.prices,
    sort: sort ?? this.sort,
  );

  bool matches(Product p) =>
      (shops.isEmpty || shops.contains(p.shop.id)) &&
      (sizes.isEmpty || p.sizes.any(sizes.contains)) &&
      (colours.isEmpty || colours.contains(p.toneLabel)) &&
      (types.isEmpty || types.contains(p.type)) &&
      (prices.isEmpty || prices.any((b) => b.has(p.price)));

  /// The dresses that pass the filter, in the chosen order.
  List<Product> apply(List<Product> all) {
    final out = all.where(matches).toList();
    switch (sort) {
      case SortBy.featured:
        break;
      case SortBy.priceLow:
        out.sort((a, b) => a.price.compareTo(b.price));
      case SortBy.priceHigh:
        out.sort((a, b) => b.price.compareTo(a.price));
    }
    return out;
  }
}

/// The colour names that exist in the collection, in order of first use.
List<String> allColours() => {for (final p in kProducts) p.toneLabel}.toList();
