import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/my_fit.dart';
import '../data/products.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/hanging_banner.dart';
import '../widgets/product_card.dart';
import '../widgets/product_strip.dart';
import 'account_screen.dart';
import 'collection_screen.dart';
import 'product_sheet.dart';
import 'site_page.dart';

/// The front page: the hanging banner, a few dresses and a way into the rest.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scroll = ScrollController();
  final ScrollController _offerScroll = ScrollController();
  final ScrollController _trendScroll = ScrollController();
  final ScrollController _fitScroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    _offerScroll.dispose();
    _trendScroll.dispose();
    _fitScroll.dispose();
    super.dispose();
  }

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

  /// From the banner: the dress opens hanging on its rope and hanger.
  void _pickFromBanner(
    Product p,
    Offset origin,
    Offset? Function(Product) onClosing,
  ) => showProductSheet(
    context,
    p,
    origin: origin,
    hanger: true,
    onViewCart: () => goTo(context, Routes.cart),
    onClosing: onClosing,
  );

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;

    // Four dresses, two to a row.
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);
    final cardW = (width - 2 * gridPad) / 2;
    final aspect = cardW < 260 ? 0.56 : (cardW < 400 ? 0.7 : 0.78);
    final featured = kProducts.take(4).toList();

    return SitePage(
      route: Routes.home,
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(child: _hero(context, gut, width)),
        const SliverToBoxAdapter(child: _Ticker()),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              gridPad,
              (width * 0.08).clamp(48.0, 110.0),
              gridPad,
              28,
            ),
            child: Reveal(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                runSpacing: 16,
                spacing: 20,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'NEW ON\nTHE RAIL',
                      style: display(
                        (width * 0.07).clamp(36.0, 80.0),
                        spacing: -0.04,
                        height: 0.92,
                      ),
                    ),
                  ),
                  VButton(
                    label: 'View the collection',
                    expand: false,
                    onTap: () => goTo(context, Routes.collection),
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
              childCount: featured.length,
              (context, i) => ProductCard(
                key: ValueKey(featured[i].id),
                product: featured[i],
                index: i,
                cols: 2,
                onTap: () => _pick(featured[i]),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(gridPad, 32, gridPad, 0),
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
        SliverToBoxAdapter(
          child: SizedBox(height: (width * 0.08).clamp(48.0, 110.0)),
        ),
        SliverToBoxAdapter(
          child: ListenableBuilder(
            listenable: auth,
            builder: (context, _) => _forYou(context, gut, width, gridPad),
          ),
        ),
        if (kOffers.isNotEmpty)
          SliverToBoxAdapter(child: _offers(context, gut, width)),
        if (kTrending.isNotEmpty)
          SliverToBoxAdapter(child: _trending(context, gut, width)),
        SliverToBoxAdapter(child: _aboutTeaser(context, gut, width)),
      ],
    );
  }

  /// The dresses that fit her, or a nudge to tell us her height and weight.
  Widget _forYou(
    BuildContext context,
    double gut,
    double width,
    double gridPad,
  ) {
    final pad = (width * 0.07).clamp(48.0, 100.0);
    final fits = dressesThatFit(kProducts);

    if (!auth.profile.hasBody) {
      // We do not know her size yet: a quiet prompt, not a wall.
      final signedIn = auth.signedIn;
      return Padding(
        padding: EdgeInsets.fromLTRB(gridPad, 0, gridPad, pad),
        child: Reveal(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: kSoft,
              border: Border.all(color: kBlack),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 16,
              spacing: 20,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIND DRESSES THAT FIT YOU',
                        style: display(26, spacing: -0.03),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        signedIn
                            ? 'Add your height and weight and we will pick the dresses and sizes that suit you.'
                            : 'Sign in and add your height and weight, and we will pick the dresses and sizes that suit you.',
                        style: const TextStyle(
                          color: kMute,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                VButton(
                  label: signedIn ? 'Add height & weight' : 'Sign in',
                  expand: false,
                  onTap: () => signedIn
                      ? showMeasureDialog(context, canSkip: false)
                      : showAuthDialog(context),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (fits.isEmpty) return SizedBox(height: pad / 2);

    return Padding(
      padding: EdgeInsets.only(bottom: pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gut),
            child: Reveal(
              child: SectionHead(
                kicker:
                    'FOR YOU — ${fits.length} ${fits.length == 1 ? 'DRESS FITS' : 'DRESSES FIT'} YOUR HEIGHT AND WEIGHT',
                title: 'FITS\nYOU',
                scroll: _fitScroll,
                action: VButton(
                  label: 'See them all',
                  expand: false,
                  onTap: () {
                    CollectionScreen.openWithFitsMe = true;
                    goTo(context, Routes.collection);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          ProductStrip(
            products: fits,
            padding: gut,
            controller: _fitScroll,
            onPick: _pick,
          ),
        ],
      ),
    );
  }

  /// Black band: the dresses on offer, biggest saving first.
  Widget _offers(BuildContext context, double gut, double width) {
    final pad = (width * 0.07).clamp(48.0, 100.0);
    return Container(
      color: kBlack,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(0, pad, 0, pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gut),
            child: Reveal(
              child: SectionHead(
                kicker:
                    'OFFERS — UP TO ${kOffers.first.offerPercent}% OFF · ${kOffers.length} DRESSES',
                title: 'ON OFFER\nRIGHT NOW',
                onDark: true,
                scroll: _offerScroll,
                action: OnDarkButton(
                  'All offers',
                  () => goTo(context, Routes.offers),
                  outline: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          ProductStrip(
            products: kOffers,
            padding: gut,
            controller: _offerScroll,
            onDark: true,
            onPick: _pick,
          ),
        ],
      ),
    );
  }

  /// White band: the trending dresses, ranked.
  Widget _trending(BuildContext context, double gut, double width) {
    final pad = (width * 0.07).clamp(48.0, 100.0);
    return Padding(
      padding: EdgeInsets.fromLTRB(0, pad, 0, pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gut),
            child: Reveal(
              child: SectionHead(
                kicker: 'TRENDING — MOST PICKED THIS WEEK',
                title: 'TRENDING\nNOW',
                scroll: _trendScroll,
                action: VButton(
                  label: 'All trending',
                  expand: false,
                  onTap: () => goTo(context, Routes.trending),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          ProductStrip(
            products: kTrending,
            padding: gut,
            controller: _trendScroll,
            showTrend: false,
            onPick: _pick,
          ),
        ],
      ),
    );
  }

  Widget _aboutTeaser(BuildContext context, double gut, double width) {
    final size = (width * 0.06).clamp(30.0, 84.0);
    return Container(
      color: kBlack,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        gut,
        (width * 0.07).clamp(48.0, 100.0),
        gut,
        (width * 0.07).clamp(48.0, 100.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Text('ABOUT VANGYO', style: mono(color: kWhite)),
          ),
          const SizedBox(height: 18),
          Reveal(
            child: Text(
              "PERINTHALMANNA'S\nDRESS RAIL.",
              style: display(
                size,
                color: kWhite,
                spacing: -0.045,
                height: 0.92,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Reveal(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: const Text(
                "One rail for every women's dress shop in Perinthalmanna, Kerala. "
                'Pick your favourite dress from your favourite shop, then call the shop to hold it.',
                style: TextStyle(
                  color: Color(0xFFC4C4C4),
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Reveal(
            child: OnDarkButton(
              'About VANGYO',
              () => goTo(context, Routes.about),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, double gut, double width) {
    final h1 = (width * 0.07).clamp(40.0, 96.0);
    final word = (width * 0.30).clamp(140.0, 460.0);

    return ClipRect(
      child: ColoredBox(
        color: kWhite,
        child: Stack(
          children: [
            // Huge outlined word, drifting sideways as the page scrolls.
            Positioned(
              left: 0,
              bottom: -word * 0.14,
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _scroll,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(
                      _scroll.hasClients ? -_scroll.offset * 0.15 : 0,
                      0,
                    ),
                    child: child,
                  ),
                  child: Text(
                    'VANGYO',
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: word,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -word * 0.04,
                      height: 0.8,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 1
                        ..color = kBlack.withValues(alpha: 0.13),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: (width * 0.05).clamp(28.0, 60.0)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: gut),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      runSpacing: 20,
                      spacing: 32,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'THE HANGING COLLECTION — WOMEN — VOL. 01',
                              style: mono(color: kBlack),
                            ),
                            const SizedBox(height: 18),
                            Semantics(
                              header: true,
                              child: Text(
                                'PICK IT\nOFF THE RAIL.',
                                style: display(h1, color: kBlack),
                              ),
                            ),
                          ],
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: const Text(
                            'A whole rail of dresses. Scroll the rail, drag it, or just stop it with your cursor — then take the one you want.',
                            style: TextStyle(
                              color: Color(0xFF3D3D3D),
                              fontSize: 15,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: (width * 0.04).clamp(20.0, 44.0)),
                  HangingBanner(onPick: _pickFromBanner, pageScroll: _scroll),
                  Padding(
                    padding: EdgeInsets.fromLTRB(gut, 0, gut, 22),
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '← DRAG THE RAIL →',
                            style: mono(size: 11, color: kMute),
                          ),
                          if (width >= 640)
                            Text(
                              'TAP A DRESS TO TURN IT · TAP AGAIN TO ZOOM IN',
                              style: mono(size: 11, color: kMute),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ticker extends StatelessWidget {
  const _Ticker();

  static const _items = [
    "Perinthalmanna's dress shops, one rail",
    '✕',
    'Offers on selected dresses',
    '✕',
    'Call the shop to hold your dress',
    '✕',
    'Try it on, pay at the shop',
    '✕',
  ];

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: kWhite,
        border: Border(
          top: BorderSide(color: kBlack),
          bottom: BorderSide(color: kBlack),
        ),
      ),
      child: MarqueeStrip(items: _items),
    );
  }
}
