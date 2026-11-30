import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/filters.dart';
import 'package:vangyo/data/products.dart';

void main() {
  test('empty filter keeps every dress', () {
    expect(DressFilter.none.apply(kProducts).length, kProducts.length);
    expect(DressFilter.none.activeCount, 0);
  });

  test('filters combine across groups and match within a group', () {
    const mini = DressFilter(types: {DressType.mini});
    expect(
      mini.apply(kProducts).every((p) => p.type == DressType.mini),
      isTrue,
    );
    expect(mini.apply(kProducts), isNotEmpty);

    final shop = kProducts.first.shop.id;
    final f = DressFilter(shops: {shop}, sizes: {'XS', 'XL'});
    for (final p in f.apply(kProducts)) {
      expect(p.shop.id, shop);
      expect(p.sizes.any({'XS', 'XL'}.contains), isTrue);
    }
    expect(f.activeCount, 2);
  });

  test('size filter only returns dresses that come in that size', () {
    for (final size in kSizes) {
      final out = DressFilter(sizes: {size}).apply(kProducts);
      expect(out.every((p) => p.sizes.contains(size)), isTrue);
    }
  });

  test('price bands and sorting', () {
    final cheap = const DressFilter(
      prices: {PriceBand.under1500},
    ).apply(kProducts);
    expect(cheap.every((p) => p.price < 1500), isTrue);

    final asc = const DressFilter(
      sort: SortBy.priceLow,
    ).apply(kProducts).map((p) => p.price).toList();
    expect(asc, [...asc]..sort());
    final desc = const DressFilter(
      sort: SortBy.priceHigh,
    ).apply(kProducts).map((p) => p.price).toList();
    expect(desc, [...desc]..sort((a, b) => b.compareTo(a)));
  });

  test('every dress has at least one size', () {
    for (final p in kProducts) {
      expect(p.sizes, isNotEmpty, reason: p.id);
    }
  });
}
