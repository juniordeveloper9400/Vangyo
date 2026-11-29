import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../data/bag.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/hanging_banner.dart';
import '../widgets/dress.dart';
import 'bag_drawer.dart';
import 'product_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey<ScaffoldState> _scaffold = GlobalKey();
  final GlobalKey _shopKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _shopsKey = GlobalKey();
  Tone? _filter;
  Shop? _shopFilter;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openBag() => _scaffold.currentState?.openEndDrawer();

  void _pick(Product p) => showProductSheet(context, p, onViewBag: _openBag);

  void _goTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);
    } else if (_scroll.hasClients) {
      // The section is lazily built and not on screen yet: jump near it.
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final products = kProducts
        .where((p) => (_filter == null || p.tone == _filter) && (_shopFilter == null || p.shop.id == _shopFilter!.id))
        .toList();

    return Scaffold(
      key: _scaffold,
      endDrawer: const BagDrawer(),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          _header(context, gut, width),
          SliverToBoxAdapter(child: _hero(context, gut, width)),
          const SliverToBoxAdapter(child: _Ticker()),
          SliverToBoxAdapter(child: _shopHeader(gut, width)),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: gut),
            sliver: SliverLayoutBuilder(builder: (context, constraints) {
              final cols = (constraints.crossAxisExtent / 290).floor().clamp(1, 5);
              return SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  childAspectRatio: cols == 1 ? 0.8 : 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  childCount: products.length,
                  (context, i) => ProductCard(
                    key: ValueKey('${products[i].id}-$cols'),
                    product: products[i],
                    index: i,
                    cols: cols,
                    number: kProducts.indexOf(products[i]) + 1,
                    onTap: () => _pick(products[i]),
                  ),
                ),
              );
            }),
          ),
          if (products.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: gut, vertical: 40),
                child: Text(
                  '${_shopFilter?.name ?? 'This shop'} has no dresses on the rail yet - check back soon.'.toUpperCase(),
                  style: mono(color: kMute),
                ),
              ),
            ),
          SliverToBoxAdapter(child: _shops(gut, width)),
          SliverToBoxAdapter(child: _about(gut, width)),
          SliverToBoxAdapter(child: _footer(gut)),
        ],
      ),
    );
  }

  // ───────── Header ─────────

  Widget _header(BuildContext context, double gut, double width) {
    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      toolbarHeight: 64,
      titleSpacing: gut,
      backgroundColor: kBlack,
      foregroundColor: kWhite,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: const Border(bottom: BorderSide(color: kBlack)),
      actionsPadding: EdgeInsets.only(right: gut),
      title: Row(
        children: [
          Hoverable(
            onTap: () => _scroll.animateTo(0, duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic),
            semanticLabel: 'VANGYO — back to top',
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(size: const Size(22, 22), painter: _LogoMark()),
                const SizedBox(width: 10),
                const Text('VANGYO', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 4, color: kWhite)),
              ],
            ),
          ),
          const Spacer(),
          if (width >= 640) ...[
            _NavLink('Shop', () => _goTo(_shopKey)),
            const SizedBox(width: 32),
            _NavLink('Shops', () => _goTo(_shopsKey)),
            const SizedBox(width: 32),
            _NavLink('About', () => _goTo(_aboutKey)),
            const SizedBox(width: 32),
          ],
        ],
      ),
      actions: [_BagButton(onTap: _openBag)],
    );
  }

  // ───────── Hero ─────────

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
                    offset: Offset(_scroll.hasClients ? -_scroll.offset * 0.15 : 0, 0),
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
                            Text('THE HANGING COLLECTION — WOMEN — VOL. 01', style: mono(color: kBlack)),
                            const SizedBox(height: 14),
                            Semantics(
                              header: true,
                              child: Text('PICK IT\nOFF THE RAIL.', style: display(h1, color: kBlack)),
                            ),
                          ],
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: const Text(
                            'A whole rail of dresses. Scroll the rail, drag it, or just stop it with your cursor — then take the one you want.',
                            style: TextStyle(color: Color(0xFF3D3D3D), fontSize: 15, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: (width * 0.04).clamp(20.0, 44.0)),
                  HangingBanner(onPick: _pick, pageScroll: _scroll),
                  Padding(
                    padding: EdgeInsets.fromLTRB(gut, 0, gut, 22),
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('← DRAG THE RAIL →', style: mono(size: 11, color: kMute)),
                          if (width >= 640) Text('TAP A DRESS TO TURN IT · TAP AGAIN TO ZOOM IN', style: mono(size: 11, color: kMute)),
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

  // ───────── Shop ─────────

  Widget _shopHeader(double gut, double width) {
    final size = (width * 0.08).clamp(44.0, 112.0);
    return Padding(
      key: _shopKey,
      padding: EdgeInsets.fromLTRB(gut, (width * 0.09).clamp(56.0, 120.0), gut, (width * 0.04).clamp(24.0, 44.0)),
      child: Reveal(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          runSpacing: 20,
          spacing: 20,
          children: [
            Semantics(header: true, child: Text('THE RAIL', style: display(size, spacing: -0.04, height: 0.9))),
            Wrap(
              spacing: 8,
              children: [
                _Chip('All', _filter == null, () => setState(() => _filter = null)),
                _Chip('White', _filter == Tone.white, () => setState(() => _filter = Tone.white)),
                _Chip('Black', _filter == Tone.black, () => setState(() => _filter = Tone.black)),
                _Chip('Colour', _filter == Tone.colour, () => setState(() => _filter = Tone.colour)),
                if (_shopFilter != null) _Chip('${_shopFilter!.name} ✕', true, () => setState(() => _shopFilter = null)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ───────── Shops ─────────

  void _filterByShop(Shop shop) {
    setState(() {
      _shopFilter = shop;
      _filter = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(_shopKey));
  }

  Widget _shops(double gut, double width) {
    final size = (width * 0.08).clamp(44.0, 112.0);
    return Padding(
      key: _shopsKey,
      padding: EdgeInsets.fromLTRB(gut, (width * 0.09).clamp(56.0, 120.0), gut, (width * 0.07).clamp(40.0, 100.0)),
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
                Semantics(header: true, child: Text('THE SHOPS', style: display(size, spacing: -0.04, height: 0.9))),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: const Text(
                    'Every dress on the rail comes from one of these boutiques. Tap a shop to see only its dresses.',
                    style: TextStyle(color: kMute, fontSize: 15, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: (width * 0.04).clamp(24.0, 44.0)),
          LayoutBuilder(builder: (context, c) {
            final cols = (c.maxWidth / 300).floor().clamp(1, 4);
            final cardW = c.maxWidth / cols;
            return Wrap(
              children: [
                for (var i = 0; i < kShops.length; i++)
                  SizedBox(
                    width: cardW,
                    child: _ShopCard(
                      shop: kShops[i],
                      number: i + 1,
                      first: i < cols,
                      leftEdge: i % cols == 0,
                      count: kProducts.where((p) => p.shop.id == kShops[i].id).length,
                      onTap: () => _filterByShop(kShops[i]),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ───────── About ─────────

  Widget _about(double gut, double width) {
    final size = (width * 0.105).clamp(44.0, 168.0);
    const facts = [
      ('FULLY LINED', 'Fluid, breathable fabrics that drape beautifully and never cling in the wrong places.'),
      ('SMALL RUNS', "Every drop is made in limited numbers. When it's off the rail, it's gone."),
      ('30 DAYS', 'Not the one? Send it back within 30 days, no questions asked.'),
    ];

    return Container(
      key: _aboutKey,
      color: kBlack,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(gut, (width * 0.09).clamp(56.0, 120.0), gut, (width * 0.06).clamp(32.0, 80.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'BLACK.\n'),
                    TextSpan(
                      text: 'WHITE.\n',
                      style: TextStyle(
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 2
                          ..color = kWhite,
                      ),
                    ),
                    const TextSpan(text: 'NOTHING IN BETWEEN.'),
                  ],
                ),
                style: display(size, color: kWhite, spacing: -0.045, height: 0.88),
              ),
            ),
          ),
          SizedBox(height: (width * 0.08).clamp(48.0, 110.0)),
          Wrap(
            spacing: 48,
            runSpacing: 8,
            children: [
              for (var i = 0; i < facts.length; i++)
                Reveal(
                  delay: Duration(milliseconds: 100 * i),
                  child: Container(
                    width: 300,
                    margin: const EdgeInsets.only(bottom: 28),
                    padding: const EdgeInsets.only(top: 20),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: kWhite))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(facts[i].$1, style: display(28, color: kWhite, spacing: -0.02, height: 1.1)),
                        const SizedBox(height: 10),
                        Text(facts[i].$2, style: const TextStyle(color: Color(0xFFC4C4C4), height: 1.45)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────── Footer ─────────

  Widget _footer(double gut) {
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      color: kWhite,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(gut, 28, gut, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'VANGYO',
              style: display((width * 0.21).clamp(64.0, 320.0), spacing: -0.05, height: 0.8),
            ),
          ),
          const SizedBox(height: 20),
          Text('© 2026 VANGYO. ALL RIGHTS RESERVED.', style: mono(color: kMute, spacing: 0.1)),
        ],
      ),
    );
  }
}

// ───────── Small pieces ─────────

class _Ticker extends StatelessWidget {
  const _Ticker();

  static const _items = [
    'Free shipping over ₹1,499',
    '✕',
    '30-day returns',
    '✕',
    'Small runs only',
    '✕',
    'Made for women, made to move',
    '✕',
  ];

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: kWhite,
        border: Border(top: BorderSide(color: kBlack), bottom: BorderSide(color: kBlack)),
      ),
      child: MarqueeStrip(items: _items),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: label,
      builder: (_, active) => Container(
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: active ? kWhite : Colors.transparent)),
        ),
        child: Text(label.toUpperCase(), style: mono(color: kWhite)),
      ),
    );
  }
}

class _BagButton extends StatelessWidget {
  const _BagButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: 'Open bag',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: active ? kWhite : kBlack,
          border: Border.all(color: kWhite),
        ),
        child: ListenableBuilder(
          listenable: bag,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('BAG', style: mono(weight: FontWeight.w600, color: active ? kBlack : kWhite)),
              const SizedBox(width: 10),
              _Count(bag.count, onDark: !active),
            ],
          ),
        ),
      ),
    );
  }
}

/// The little pill with the bag count; it pops whenever the number changes.
class _Count extends StatelessWidget {
  const _Count(this.count, {required this.onDark});

  final int count;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: 1.5, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        constraints: const BoxConstraints(minWidth: 22),
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onDark ? kWhite : kBlack,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text('$count', style: mono(size: 11, weight: FontWeight.w700, spacing: 0, color: onDark ? kBlack : kWhite)),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.selected, this.onTap);

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: 'Show $label',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? kBlack : (active ? kSoft : kWhite),
          border: Border.all(color: kBlack),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(label.toUpperCase(), style: mono(color: selected ? kWhite : kBlack)),
      ),
    );
  }
}

class _LogoMark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 32;
    canvas.drawPath(
      Path()
        ..moveTo(5 * s, 7 * s)
        ..lineTo(16 * s, 27 * s)
        ..lineTo(27 * s, 7 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * s
        ..strokeJoin = StrokeJoin.round
        ..color = kWhite,
    );
  }

  @override
  bool shouldRepaint(_LogoMark old) => false;
}

/// One boutique in the shops section.
class _ShopCard extends StatelessWidget {
  const _ShopCard({
    required this.shop,
    required this.number,
    required this.first,
    required this.leftEdge,
    required this.count,
    required this.onTap,
  });

  final Shop shop;
  final int number;
  final bool first;
  final bool leftEdge;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: kBlack);
    return Hoverable(
      onTap: onTap,
      semanticLabel: '${shop.name}, ${shop.city}, $count dresses',
      builder: (context, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 230,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: active ? kBlack : kWhite,
          border: Border(
            top: first ? line : BorderSide.none,
            left: leftEdge ? line : BorderSide.none,
            right: line,
            bottom: line,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: active ? kWhite : kBlack),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(number.toString().padLeft(2, '0'), style: mono(size: 11)),
                  Text(active ? 'VIEW →' : '', style: mono(size: 11)),
                ],
              ),
              const Spacer(),
              Text(shop.name.toUpperCase(), maxLines: 2, overflow: TextOverflow.ellipsis, style: display(26, spacing: -0.02, height: 1.05)),
              const SizedBox(height: 8),
              Text(
                shop.tagline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, height: 1.35, color: active ? const Color(0xFFC4C4C4) : kMute),
              ),
              const SizedBox(height: 12),
              Text(
                '${shop.city} · EST. ${shop.since} · ${count == 0 ? 'SOON' : '$count ${count == 1 ? 'DRESS' : 'DRESSES'}'}'.toUpperCase(),
                style: mono(size: 11, spacing: 0.08),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One cell of the shop grid.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.index,
    required this.cols,
    required this.number,
    required this.onTap,
  });

  final Product product;
  final int index;
  final int cols;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: kBlack);
    final border = Border(
      top: index < cols ? line : BorderSide.none,
      left: index % cols == 0 ? line : BorderSide.none,
      right: line,
      bottom: line,
    );

    return Reveal(
      delay: Duration(milliseconds: 70 * (index % cols)),
      child: Hoverable(
        onTap: onTap,
        semanticLabel: '${product.name}, ${inr(product.price)}, ${product.toneLabel}, ${product.shop.name}',
        builder: (context, active) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(color: active ? kBlack : kWhite, border: border),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(color: active ? kWhite : kBlack),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(number.toString().padLeft(2, '0'), style: mono(size: 11)),
                    ListenableBuilder(
                      listenable: bag,
                      builder: (_, _) => Text(bag.contains(product) ? '✓ IN BAG' : '', style: mono(size: 11)),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        offset: active ? const Offset(0, -0.04) : Offset.zero,
                        child: AnimatedRotation(
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          turns: active ? -3 / 360 : 0,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            scale: active ? 1.05 : 1,
                            child: DressView(product, hanger: false),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        product.name.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(inr(product.price), style: mono(size: 15, weight: FontWeight.w600, spacing: 0)),
                  ],
                ),
                const SizedBox(height: 4),
                Opacity(
                  opacity: 0.6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text('${product.shop.name} · ${product.toneLabel}'.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(size: 11, spacing: 0.1)),
                      ),
                      Text(active ? 'PICK →' : '', style: mono(size: 11, spacing: 0.1)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
