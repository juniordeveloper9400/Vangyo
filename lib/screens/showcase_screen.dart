import 'package:flutter/material.dart';

import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_sheet.dart';
import 'site_page.dart';

/// Every dress on offer, biggest saving first.
class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final best = kOffers.isEmpty ? 0 : kOffers.first.offerPercent;
    return _Showcase(
      route: Routes.offers,
      title: 'OFFERS',
      subtitle: kOffers.isEmpty
          ? 'NO OFFERS RIGHT NOW'
          : '${kOffers.length} DRESSES · UP TO $best% OFF',
      blurb:
          'Offer prices at the boutiques of $kShopCity. Call the shop to hold your '
          'dress, then try it on and pay the offer price in the shop.',
      products: kOffers,
      showTrend: true,
    );
  }
}

/// The dresses everyone is picking, number 1 first.
class TrendingScreen extends StatelessWidget {
  const TrendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Showcase(
      route: Routes.trending,
      title: 'TRENDING',
      subtitle: '${kTrending.length} DRESSES · MOST PICKED THIS WEEK',
      blurb:
          'The dresses everyone in $kShopCity is picking right now, most picked first.',
      products: kTrending,
      showTrend: false,
    );
  }
}

class _Showcase extends StatelessWidget {
  const _Showcase({
    required this.route,
    required this.title,
    required this.subtitle,
    required this.blurb,
    required this.products,
    required this.showTrend,
  });

  final String route;
  final String title;
  final String subtitle;
  final String blurb;
  final List<Product> products;
  final bool showTrend;

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);
    final cardW = (width - 2 * gridPad) / 2;
    final aspect = cardW < 260 ? 0.56 : (cardW < 400 ? 0.7 : 0.78);
    final size = (width * 0.08).clamp(36.0, 88.0);

    return SitePage(
      route: route,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              gridPad,
              (width * 0.08).clamp(48.0, 110.0),
              gridPad,
              28,
            ),
            child: Reveal(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: display(size, spacing: -0.04, height: 0.9),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(subtitle, style: mono(color: kMute)),
                  const SizedBox(height: 18),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      blurb,
                      style: const TextStyle(
                        color: kMute,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gridPad),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: aspect,
            ),
            delegate: SliverChildBuilderDelegate(
              childCount: products.length,
              (context, i) => ProductCard(
                key: ValueKey('$route-${products[i].id}'),
                product: products[i],
                index: i,
                cols: 2,
                showTrend: showTrend,
                onTap: () => showProductSheet(
                  context,
                  products[i],
                  onViewCart: () => goTo(context, Routes.cart),
                ),
              ),
            ),
          ),
        ),
        if (products.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gridPad),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(border: Border.all(color: kBlack)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NOTHING HERE RIGHT NOW.', style: mono(color: kMute)),
                    const SizedBox(height: 16),
                    VButton(
                      label: 'See the collection',
                      expand: false,
                      onTap: () => goTo(context, Routes.collection),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(gridPad, 32, gridPad, 72),
            child: Align(
              alignment: Alignment.centerLeft,
              child: VButton(
                label: 'See all ${kProducts.length} dresses',
                expand: false,
                onTap: () => goTo(context, Routes.collection),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
