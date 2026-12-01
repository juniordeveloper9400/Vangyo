import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/filters.dart';
import '../data/my_fit.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'account_screen.dart';
import 'filter_panel.dart';
import 'product_sheet.dart';
import 'site_page.dart';

/// The whole collection, two dresses to a row, with the filter funnel.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  /// Set by the home page so the collection opens showing what fits her.
  static bool openWithFitsMe = false;

  static bool takeFitsMe() {
    final v = openWithFitsMe;
    openWithFitsMe = false;
    return v;
  }

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  // Opened from "dresses that fit you" on the home page: start with that on.
  DressFilter _f = CollectionScreen.takeFitsMe()
      ? const DressFilter(fitsMe: true)
      : DressFilter.none;

  void _pick(
    Product p, [
    Offset? origin,
    Offset? Function(Product)? onClosing,
  ]) => showProductSheet(
    context,
    p,
    origin: origin,
    onViewCart: () => goTo(context, Routes.cart),
    onClosing: onClosing,
  );

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: auth, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    // Without her size there is nothing to match, so the "fits me" filter waits.
    final f = !auth.profile.hasBody && _f.fitsMe
        ? _f.copyWith(fitsMe: false)
        : _f;
    final products = f.apply(kProducts);

    // Two dresses to a row, in a column that does not stretch on wide screens.
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);
    final cardW = (width - 2 * gridPad) / 2;
    final aspect = cardW < 260 ? 0.56 : (cardW < 400 ? 0.7 : 0.78);

    return SitePage(
      route: Routes.collection,
      slivers: [
        SliverToBoxAdapter(
          child: _collectionHeader(gut, width, gridPad, products.length),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(gridPad, 0, gridPad, 0),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: aspect,
            ),
            delegate: SliverChildBuilderDelegate(
              childCount: products.length,
              (context, i) => ProductCard(
                key: ValueKey(products[i].id),
                product: products[i],
                index: i,
                cols: 2,
                onTap: () => _pick(products[i]),
              ),
            ),
          ),
        ),
        if (products.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gridPad, vertical: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(border: Border.all(color: kBlack)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NO DRESSES MATCH THESE FILTERS.',
                      style: mono(color: kMute),
                    ),
                    const SizedBox(height: 16),
                    VButton(
                      label: 'Clear filters',
                      expand: false,
                      onTap: () => setState(() => _f = DressFilter.none),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 72)),
      ],
    );
  }

  Future<void> _openFilters() async {
    final next = await showFilterPanel(context, _f);
    if (next != null && mounted) setState(() => _f = next);
  }

  /// The removable chips showing what is currently filtered.
  List<(String, DressFilter Function())> _activeChips() => [
    for (final id in _f.shops)
      (
        kShops.firstWhere((s) => s.id == id).name,
        () => _f.copyWith(shops: {..._f.shops}..remove(id)),
      ),
    for (final s in _f.sizes)
      ('Size $s', () => _f.copyWith(sizes: {..._f.sizes}..remove(s))),
    for (final c in _f.colours)
      (c, () => _f.copyWith(colours: {..._f.colours}..remove(c))),
    for (final t in _f.types)
      (t.label, () => _f.copyWith(types: {..._f.types}..remove(t))),
    for (final b in _f.prices)
      (b.label, () => _f.copyWith(prices: {..._f.prices}..remove(b))),
    if (_f.fitsMe) ('Fits me', () => _f.copyWith(fitsMe: false)),
  ];

  Widget _collectionHeader(
    double gut,
    double width,
    double gridPad,
    int shown,
  ) {
    final size = (width * 0.08).clamp(44.0, 112.0);
    final chips = _activeChips();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        gridPad,
        (width * 0.08).clamp(48.0, 110.0),
        gridPad,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: 16,
              spacing: 20,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'THE COLLECTION',
                        style: display(
                          size.clamp(36.0, 88.0),
                          spacing: -0.04,
                          height: 0.9,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$shown ${shown == 1 ? 'DRESS' : 'DRESSES'} · ${kShops.length} SHOPS · $kShopCity, $kShopState',
                      style: mono(color: kMute),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (auth.signedIn) ...[
                      _FitsMeButton(
                        on: _f.fitsMe && auth.profile.hasBody,
                        count: dressesThatFit(kProducts).length,
                        onTap: () async {
                          if (!auth.profile.hasBody) {
                            await showMeasureDialog(context, canSkip: false);
                            return;
                          }
                          setState(
                            () => _f = _f.copyWith(fitsMe: !_f.fitsMe),
                          );
                        },
                      ),
                      const SizedBox(width: 10),
                    ],
                    _FilterButton(count: _f.activeCount, onTap: _openFilters),
                  ],
                ),
              ],
            ),
          ),
          if (chips.isNotEmpty || _f.sort != SortBy.featured) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_f.sort != SortBy.featured)
                  _ActiveChip(
                    _f.sort.label,
                    () =>
                        setState(() => _f = _f.copyWith(sort: SortBy.featured)),
                  ),
                for (final c in chips)
                  _ActiveChip(c.$1, () => setState(() => _f = c.$2())),
                if (chips.length > 1)
                  Hoverable(
                    onTap: () => setState(() => _f = DressFilter.none),
                    semanticLabel: 'Clear all filters',
                    builder: (_, active) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Text(
                        'CLEAR ALL',
                        style: mono(weight: FontWeight.w600).copyWith(
                          decoration: TextDecoration.underline,
                          decorationThickness: active ? 2 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The funnel button that opens the filter panel.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: count == 0
          ? 'Filter dresses'
          : 'Filter dresses, $count active',
      builder: (_, active) {
        final dark = !active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: dark ? kBlack : kWhite,
            border: Border.all(color: kBlack),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.filter_alt_outlined,
                size: 20,
                color: dark ? kWhite : kBlack,
              ),
              const SizedBox(width: 10),
              Text(
                'FILTER',
                style: mono(
                  size: 13,
                  weight: FontWeight.w700,
                  color: dark ? kWhite : kBlack,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 10),
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: dark ? kWhite : kBlack,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: mono(
                      size: 11,
                      weight: FontWeight.w700,
                      spacing: 0,
                      color: dark ? kBlack : kWhite,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A chosen filter, shown under the heading; tap to remove it.
class _ActiveChip extends StatelessWidget {
  const _ActiveChip(this.label, this.onRemove);

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onRemove,
      semanticLabel: 'Remove filter $label',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? kBlack : kSoft,
          border: Border.all(color: kBlack),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '${label.toUpperCase()}  ✕',
          style: mono(color: active ? kWhite : kBlack),
        ),
      ),
    );
  }
}

/// "Fits me": shows only the dresses that suit her height and weight. Asks for
/// them first if she has not added them.
class _FitsMeButton extends StatelessWidget {
  const _FitsMeButton({
    required this.on,
    required this.count,
    required this.onTap,
  });

  final bool on;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final known = auth.profile.hasBody;
    return Hoverable(
      onTap: onTap,
      semanticLabel: known
          ? (on ? 'Show all dresses' : 'Show only dresses that fit me')
          : 'Add my height and weight',
      builder: (_, active) {
        final dark = on ^ active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: dark ? kBlack : kWhite,
            border: Border.all(color: kBlack),
          ),
          child: Text(
            known ? 'FITS ME · $count' : 'ADD MY SIZE',
            style: mono(
              size: 13,
              weight: FontWeight.w700,
              color: dark ? kWhite : kBlack,
            ),
          ),
        );
      },
    );
  }
}
