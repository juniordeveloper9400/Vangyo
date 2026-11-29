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
  final GlobalKey _resultsKey = GlobalKey();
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

  void _pick(Product p, [Offset? origin]) => showProductSheet(context, p, origin: origin, onViewBag: _openBag);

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

    // Two dresses to a row, in a column that does not stretch on wide screens.
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);
    final cardW = (width - 2 * gridPad) / 2;
    final aspect = cardW < 260 ? 0.56 : (cardW < 400 ? 0.7 : 0.78);

    return Scaffold(
      key: _scaffold,
      endDrawer: const BagDrawer(),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          _header(context, gut, width),
          SliverToBoxAdapter(child: _hero(context, gut, width)),
          const SliverToBoxAdapter(child: _Ticker()),
          SliverToBoxAdapter(child: _shopPicker(gut, width, products.length)),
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
                  key: ValueKey('${products[i].id}-${_shopFilter?.id}'),
                  product: products[i],
                  index: i,
                  cols: 2,
                  number: kProducts.indexOf(products[i]) + 1,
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
                  child: Text(
                    (_shopFilter == null
                            ? 'No dresses match this colour.'
                            : '${_shopFilter!.name} has no dresses on the rail yet - check back soon.')
                        .toUpperCase(),
                    style: mono(color: kMute),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 56)),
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
                            _Tag(kTagline, onTap: () => _goTo(_shopsKey)),
                            const SizedBox(height: 18),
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

  // ───────── Shops → their dresses ─────────

  /// Picks a shop (null = all shops) and brings its dresses into view.
  void _selectShop(Shop? shop) {
    setState(() {
      _shopFilter = shop;
      _filter = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultsKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          alignment: 0.12, // just under the pinned navbar, so the dresses fill the screen
        );
      }
    });
  }

  int _countFor(Shop? shop) => shop == null ? kProducts.length : kProducts.where((p) => p.shop.id == shop.id).length;

  Widget _shopPicker(double gut, double width, int shown) {
    final size = (width * 0.08).clamp(44.0, 112.0);
    final shop = _shopFilter;
    final gridPad = ((width - 1000) / 2).clamp(gut, double.infinity);

    return Padding(
      key: _shopsKey,
      padding: EdgeInsets.fromLTRB(gut, (width * 0.08).clamp(48.0, 110.0), gut, 0),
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
                    'Every dress comes from one of these boutiques, all in Perinthalmanna, Kerala. Pick a shop to see its dresses.',
                    style: TextStyle(color: kMute, fontSize: 15, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: (width * 0.03).clamp(20.0, 36.0)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ShopTab(label: 'All shops', count: _countFor(null), selected: shop == null, onTap: () => _selectShop(null)),
              for (final s in kShops)
                _ShopTab(label: s.name, count: _countFor(s), selected: shop?.id == s.id, onTap: () => _selectShop(s)),
            ],
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _ShopPanel(key: ValueKey(shop?.id ?? 'all'), shop: shop, dresses: _countFor(shop), shops: kShops.length),
          ),
          const SizedBox(height: 36),
          // Header of the dresses below: what is shown + the colour filter.
          Padding(
            key: _resultsKey,
            padding: EdgeInsets.symmetric(horizontal: gridPad - gut),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 12,
              spacing: 16,
              children: [
                Text(
                  'DRESSES FROM ${(shop?.name ?? 'all shops').toUpperCase()} · $shown',
                  style: mono(weight: FontWeight.w600),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Chip('All', _filter == null, () => setState(() => _filter = null)),
                    _Chip('White', _filter == Tone.white, () => setState(() => _filter = Tone.white)),
                    _Chip('Black', _filter == Tone.black, () => setState(() => _filter = Tone.black)),
                    _Chip('Colour', _filter == Tone.colour, () => setState(() => _filter = Tone.colour)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ───────── About ─────────

  Widget _about(double gut, double width) {
    final size = (width * 0.072).clamp(30.0, 110.0);
    final dresses = kProducts.length;
    final stocked = kShops.where((sh) => kProducts.any((p) => p.shop.id == sh.id)).length;

    const steps = [
      ('01', 'PICK', 'Scroll the rail, turn a dress to the front and zoom in. See its fabric, fit, price and the shop that sells it.'),
      ('02', 'CALL', 'Tap "Call to hold" on any dress. The shop keeps it aside for you - tell them the style number and your size.'),
      ('03', 'VISIT', 'Walk in, try it on and pay at the shop. If it is not the one, you have lost nothing.'),
    ];
    final stats = [
      ('${kShops.length}', 'SHOPS'),
      ('$dresses', 'DRESSES ON THE RAIL'),
      ('1', 'TOWN - PERINTHALMANNA'),
    ];
    const grey = Color(0xFFC4C4C4);

    return Container(
      key: _aboutKey,
      color: kBlack,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(gut, (width * 0.09).clamp(56.0, 120.0), gut, (width * 0.06).clamp(32.0, 80.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(child: Text('ABOUT VANGYO', style: mono(color: kWhite))),
          const SizedBox(height: 18),
          Reveal(
            child: Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: "PERINTHALMANNA'S\n"),
                    TextSpan(
                      text: 'DRESS RAIL.',
                      style: TextStyle(
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 2
                          ..color = kWhite,
                      ),
                    ),
                  ],
                ),
                style: display(size, color: kWhite, spacing: -0.045, height: 0.9),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Reveal(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: const Text(
                "VANGYO puts the women's dress shops of Perinthalmanna, Kerala on one rail. "
                'Every boutique shows its dresses here, so you can see what the whole town has, '
                'pick your favourite dress from your favourite shop, and call the shop to hold it for you.',
                style: TextStyle(color: grey, fontSize: 17, height: 1.5),
              ),
            ),
          ),
          SizedBox(height: (width * 0.05).clamp(32.0, 64.0)),
          Wrap(
            spacing: 56,
            runSpacing: 24,
            children: [
              for (final st in stats)
                Reveal(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(st.$1, style: display(56, color: kWhite, spacing: -0.03, height: 1)),
                      const SizedBox(height: 6),
                      Text(st.$2, style: mono(size: 11, color: grey, spacing: 0.1)),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: (width * 0.06).clamp(40.0, 80.0)),
          Reveal(child: Text('HOW TO HOLD A DRESS', style: mono(color: kWhite, weight: FontWeight.w700))),
          const SizedBox(height: 16),
          Wrap(
            spacing: 48,
            runSpacing: 8,
            children: [
              for (var i = 0; i < steps.length; i++)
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
                        Text(steps[i].$1, style: mono(size: 11, color: grey)),
                        const SizedBox(height: 8),
                        Text(steps[i].$2, style: display(28, color: kWhite, spacing: -0.02, height: 1.1)),
                        const SizedBox(height: 10),
                        Text(steps[i].$3, style: const TextStyle(color: grey, height: 1.45)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Reveal(
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _OnDarkButton('Pick a dress', () => _scroll.animateTo(0, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic)),
                _OnDarkButton('See the shops', () => _goTo(_shopsKey), outline: true),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            '$stocked OF ${kShops.length} SHOPS HAVE DRESSES ON THE RAIL TODAY. THE REST ARE JOINING SOON.',
            style: mono(size: 11, color: grey, spacing: 0.08),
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

class _OnDarkButton extends StatelessWidget {
  const _OnDarkButton(this.label, this.onTap, {this.outline = false});

  final String label;
  final VoidCallback onTap;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: label,
      builder: (_, active) {
        final filled = outline ? active : !active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(color: filled ? kWhite : kBlack, border: Border.all(color: kWhite)),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: filled ? kBlack : kWhite),
          ),
        );
      },
    );
  }
}

const String kTagline = 'Pick your fav dress from your fav shop';

/// The black "pick your fav dress from your fav shop" tag.
class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Hoverable(
      onTap: onTap,
      focusable: false,
      semanticLabel: label,
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? kWhite : kBlack,
          border: Border.all(color: kBlack),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label.toUpperCase(),
                style: mono(size: 11, weight: FontWeight.w700, spacing: 0.1, color: active ? kBlack : kWhite),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Text('↓', style: mono(size: 12, weight: FontWeight.w700, spacing: 0, color: active ? kBlack : kWhite)),
            ],
          ],
        ),
      ),
    );
    return pill;
  }
}

class _Ticker extends StatelessWidget {
  const _Ticker();

  static const _items = [
    "Perinthalmanna's dress shops, one rail",
    '✕',
    'Call the shop to hold your dress',
    '✕',
    'Try it on, pay at the shop',
    '✕',
    kTagline,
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

/// One selectable shop name.
class _ShopTab extends StatelessWidget {
  const _ShopTab({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: '$label, $count ${count == 1 ? 'dress' : 'dresses'}${selected ? ', selected' : ''}',
      builder: (_, active) {
        final fg = selected ? kWhite : kBlack;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? kBlack : (active ? kSoft : kWhite),
            border: Border.all(color: kBlack),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: fg),
              ),
              const SizedBox(width: 10),
              Text('$count', style: mono(size: 11, spacing: 0, color: fg.withValues(alpha: 0.6))),
            ],
          ),
        );
      },
    );
  }
}

/// Details of the chosen shop (or of all shops), shown above its dresses.
class _ShopPanel extends StatelessWidget {
  const _ShopPanel({super.key, required this.shop, required this.dresses, required this.shops});

  final Shop? shop;
  final int dresses;
  final int shops;

  @override
  Widget build(BuildContext context) {
    final s = shop;
    final width = MediaQuery.sizeOf(context).width;
    final dressCount = '$dresses ${dresses == 1 ? 'dress' : 'dresses'}';

    return Container(
      width: double.infinity,
      color: kBlack,
      padding: EdgeInsets.all((width * 0.025).clamp(20.0, 36.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s == null ? 'ALL SHOPS' : 'SHOP', style: mono(size: 11, color: kDim)),
          const SizedBox(height: 8),
          Text(
            (s?.name ?? 'Every dress on the rail').toUpperCase(),
            style: display((width * 0.05).clamp(28.0, 56.0), color: kWhite, spacing: -0.03, height: 0.98),
          ),
          const SizedBox(height: 10),
          Text(
            s?.tagline ?? 'Pick a shop above to see only its dresses.',
            style: const TextStyle(color: Color(0xFFC4C4C4), fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _Fact('Location', s?.location ?? '$kShopCity, $kShopState'),
              if (s != null) ...[
                _Fact('Since', '${s.since}'),
                _Fact('Speciality', s.speciality),
              ] else
                _Fact('Shops', '$shops'),
              _Fact('On the rail', dressCount),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label.toUpperCase(), style: mono(size: 10, color: kDim)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(color: kWhite, fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// One cell of the dress grid (two to a row).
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

    return LayoutBuilder(builder: (context, c) {
      final compact = c.maxWidth < 260;
      return Reveal(
        delay: Duration(milliseconds: 70 * (index % cols)),
        child: Hoverable(
          onTap: onTap,
          semanticLabel: '${product.name}, ${inr(product.price)}, ${product.toneLabel}, ${product.shop.name}',
          builder: (context, active) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: compact ? const EdgeInsets.fromLTRB(12, 12, 12, 14) : const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
                      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 8),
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
                  if (compact) ...[
                    Text(
                      product.name.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.2),
                    ),
                    const SizedBox(height: 2),
                    Text(inr(product.price), style: mono(size: 12, weight: FontWeight.w600, spacing: 0)),
                    const SizedBox(height: 2),
                    Opacity(
                      opacity: 0.6,
                      child: Text(
                        product.shop.name.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mono(size: 10, spacing: 0.08),
                      ),
                    ),
                  ] else ...[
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
                            child: Text(
                              '${product.shop.name} · ${product.toneLabel}'.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mono(size: 11, spacing: 0.1),
                            ),
                          ),
                          Text(active ? 'PICK →' : '', style: mono(size: 11, spacing: 0.1)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
