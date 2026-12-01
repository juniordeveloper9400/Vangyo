import 'package:flutter/material.dart';

import '../data/products.dart';
import '../data/wishlist.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_sheet.dart';
import 'site_page.dart';

/// The dresses saved with the heart.
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: wishlist,
      builder: (context, _) => _build(context, wishlist.products),
    );
  }

  Widget _build(BuildContext context, List<Product> products) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);
    final cardW = (width - 2 * gridPad) / 2;
    final aspect = cardW < 260 ? 0.56 : (cardW < 400 ? 0.7 : 0.78);
    final size = (width * 0.08).clamp(36.0, 88.0);

    return SitePage(
      route: Routes.wishlist,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              gridPad,
              (width * 0.08).clamp(32.0, 110.0),
              gridPad,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'WISHLIST',
                    style: display(size, spacing: -0.04, height: 0.9),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  products.isEmpty
                      ? 'NOTHING SAVED YET'
                      : '${products.length} ${products.length == 1 ? 'DRESS' : 'DRESSES'} SAVED',
                  style: mono(color: kMute),
                ),
              ],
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
                key: ValueKey('wish-${products[i].id}'),
                product: products[i],
                index: i,
                cols: 2,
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
                    const Icon(Icons.favorite_border, size: 34),
                    const SizedBox(height: 14),
                    Text(
                      'TAP THE HEART ON ANY DRESS TO SAVE IT HERE.',
                      style: mono(color: kMute),
                    ),
                    const SizedBox(height: 18),
                    VButton(
                      label: 'Browse the collection',
                      expand: false,
                      onTap: () => goTo(context, Routes.collection),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 56)),
      ],
    );
  }
}
