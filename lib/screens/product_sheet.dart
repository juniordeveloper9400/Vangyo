import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/bag.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/call.dart';
import '../widgets/common.dart';
import '../widgets/dress.dart';
import '../widgets/hanger.dart' show HangerRail;
import '../widgets/fit_box.dart';
import '../widgets/product_card.dart' show HeartButton, PriceLine, Tag;
import '../widgets/product_strip.dart';
import 'account_screen.dart' show requireSignIn;

/// Opens a dress, full screen.
///
/// From the banner ([hanger]) the dress opens hanging on its rope and hanger,
/// and you can swipe on to the other dresses. From anywhere else (collection,
/// wishlist...) it is just that one dress and its details, with related
/// dresses at the bottom. On a phone it is an app page: a back button, a heart,
/// and an "Add to cart" bar that stays at the bottom.
Future<void> showProductSheet(
  BuildContext context,
  Product product, {
  Offset? origin,
  bool hanger = false,
  VoidCallback? onViewCart,

  /// Called as the window starts closing, with the dress that is on show by
  /// then (it may not be the one that was tapped). Returns where that dress
  /// will hang on the banner, so the zoom-out can land on it.
  Offset? Function(Product current)? onClosing,
}) {
  final wide = !isApp(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 950),
    transitionBuilder: (context, anim, _, child) => child,
    pageBuilder: (context, anim, _) => Material(
      type: MaterialType.transparency,
      child: SizedBox.expand(
        child: DressViewer(
          initial: product,
          wide: wide,
          hanger: hanger,
          onViewCart: onViewCart,
          reveal: anim,
          origin: origin,
          onClosing: onClosing,
        ),
      ),
    ),
  );
}

class DressViewer extends StatefulWidget {
  const DressViewer({
    super.key,
    required this.initial,
    required this.wide,
    this.onViewCart,
    this.reveal,
    this.origin,
    this.onClosing,
    this.hanger = false,
  });

  final Product initial;
  final bool wide;
  final VoidCallback? onViewCart;

  /// The route's open/close animation: the page turns white, the dress zooms
  /// in and the details come out with it.
  final Animation<double>? reveal;

  /// Where the dress hung on the banner: the zoom starts there.
  final Offset? origin;

  /// Dresses on a rope and hangers that you can swipe through (from the
  /// banner), or just this one dress.
  final bool hanger;

  /// See [showProductSheet].
  final Offset? Function(Product current)? onClosing;

  @override
  State<DressViewer> createState() => _DressViewerState();
}

class _DressViewerState extends State<DressViewer> {
  static final int _n = kProducts.length;

  // Where the dress on show will hang on the banner (the zoom-out lands there).
  late final ValueNotifier<Offset?> _origin = ValueNotifier(widget.origin);
  bool _closingSent = false;

  // The pages repeat forever, so you can keep scrolling round the rail.
  late final int _start = _n * 500 + kProducts.indexOf(widget.initial);
  late int _abs = _start;
  late final PageController _pc = PageController(
    initialPage: _start,
    viewportFraction: widget.wide ? 0.62 : 0.72,
  );

  // Without the rail there is just one dress (a related dress replaces it).
  late Product _single = widget.initial;

  final ScrollController _pageScroll = ScrollController(); // phone
  final ScrollController _detailsScroll = ScrollController(); // wide

  String _size = 'M';
  String? _colour;
  bool _thumbsOpen = false;
  int _lastWheelMs = 0;

  Product get _product => widget.hanger ? kProducts[_abs % _n] : _single;

  Animation<double> get _reveal => widget.reveal ?? kAlwaysCompleteAnimation;

  /// The chosen colour, or the one in the photo.
  String get _colourNow {
    final names = _product.colours.map((c) => c.name);
    return _colour != null && names.contains(_colour)
        ? _colour!
        : _product.colours.first.name;
  }

  /// The chosen size, or the first one this dress comes in.
  String get _sizeNow =>
      _product.sizes.contains(_size) ? _size : _product.sizes.first;

  /// Tells the banner which dress is on show, so it can bring that one to the
  /// front and the window can zoom out onto it.
  void _closing() {
    if (_closingSent) return;
    _closingSent = true;
    final o = widget.onClosing?.call(_product);
    if (o != null) _origin.value = o;
  }

  void _revealStatus(AnimationStatus s) {
    if (s == AnimationStatus.reverse) _closing();
  }

  @override
  void initState() {
    super.initState();
    widget.reveal?.addStatusListener(_revealStatus);
  }

  @override
  void dispose() {
    widget.reveal?.removeStatusListener(_revealStatus);
    if (widget.reveal == null) _closing();
    _origin.dispose();
    _pc.dispose();
    _pageScroll.dispose();
    _detailsScroll.dispose();
    super.dispose();
  }

  void _go(int page) => _pc.animateToPage(
    page,
    duration: const Duration(milliseconds: 520),
    curve: Curves.easeOutCubic,
  );

  void _jumpTo(int productIndex) {
    var d = (productIndex - _abs) % _n;
    if (d > _n / 2) d -= _n;
    if (d != 0) _go(_abs + d);
  }

  void _toTop() {
    for (final c in [_pageScroll, _detailsScroll]) {
      if (c.hasClients) {
        c.animateTo(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  /// A related dress was tapped: show it here.
  void _showRelated(Product p) {
    if (widget.hanger) {
      _jumpTo(kProducts.indexOf(p));
    } else {
      setState(() {
        _single = p;
        _colour = null;
      });
    }
    _toTop();
  }

  /// Add to cart: she signs in first (and is asked her height and weight, with
  /// a way to skip), then the dress goes in the cart.
  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final p = _product;
    final colour = _colourNow;
    final size = _sizeNow;

    final signedIn = await requireSignIn(
      context,
      reason: 'Sign in to add ${p.name} to your cart.',
    );
    if (!signedIn || !mounted) return;

    bag.add(p, size, colour);
    nav.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${p.name} ($colour, $size) added to cart'.toUpperCase(),
          ),
          duration: const Duration(seconds: 3),
          action: widget.onViewCart == null
              ? null
              : SnackBarAction(
                  label: 'VIEW CART',
                  onPressed: widget.onViewCart!,
                ),
        ),
      );
  }

  void _onWheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final d = e.scrollDelta.dx.abs() > e.scrollDelta.dy.abs()
        ? e.scrollDelta.dx
        : e.scrollDelta.dy;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (d.abs() < 8 || now - _lastWheelMs < 380) return;
    _lastWheelMs = now;
    _go(_abs + (d > 0 ? 1 : -1));
  }

  /// The details and, under them, the related dresses.
  Widget _content() {
    final p = _product;
    final pad = widget.wide ? 40.0 : 20.0;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, anim) =>
          FadeTransition(opacity: anim, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      child: Column(
        key: ValueKey(p.id),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Details(
            product: p,
            wide: widget.wide,
            size: _sizeNow,
            onSize: (s) => setState(() => _size = s),
            colour: _colourNow,
            onColour: (c) => setState(() => _colour = c),
            onAdd: _add,
          ),
          _Related(product: p, pad: pad, onPick: _showRelated),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget stage = widget.hanger
        ? _Stage(
            controller: _pc,
            current: _abs,
            wide: widget.wide,
            topInset: widget.wide ? 0 : MediaQuery.paddingOf(context).top,
            onPage: (i) => setState(() {
              _abs = i;
              _colour = null;
            }),
            thumbsOpen: _thumbsOpen,
            onThumbs: () => setState(() => _thumbsOpen = !_thumbsOpen),
            onGo: _go,
            onJump: _jumpTo,
            onWheel: _onWheel,
            reveal: _reveal,
            origin: _origin,
          )
        : _PlainStage(
            product: _product,
            reveal: _reveal,
            origin: _origin,
            topInset: widget.wide ? 0 : MediaQuery.paddingOf(context).top,
          );

    final body = widget.wide ? _wideBody(stage) : _phoneBody(stage);

    return CallbackShortcuts(
      bindings: {
        if (widget.hanger) ...{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _go(_abs + 1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _go(_abs - 1),
        },
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(autofocus: true, child: body),
    );
  }

  // ───────── Wide: the dress on the left, the details out from behind it ─────

  Widget _wideBody(Widget stage) {
    return LayoutBuilder(
      builder: (context, c) {
        final stageW = c.maxWidth * 11 / 21;
        final detailsW = c.maxWidth - stageW;
        return AnimatedBuilder(
          animation: _reveal,
          builder: (context, _) {
            final white = _seg(_reveal, 0, 0.4, Curves.easeOut);
            final r = _seg(_reveal, 0.55, 1, Curves.easeOutCubic);
            return Stack(
              children: [
                // The page turns white behind the dress.
                Positioned.fill(
                  child: Opacity(
                    opacity: white,
                    child: const ColoredBox(color: kWhite),
                  ),
                ),
                // The details slide out from behind the dress.
                Positioned(
                  left: stageW,
                  width: detailsW,
                  top: 0,
                  bottom: 0,
                  child: Opacity(
                    opacity: r,
                    child: Transform.translate(
                      offset: Offset(-detailsW * 0.8 * (1 - r), 0),
                      child: SingleChildScrollView(
                        controller: _detailsScroll,
                        child: SizedBox(width: detailsW, child: _content()),
                      ),
                    ),
                  ),
                ),
                // The dress stage, in front of the details.
                Positioned(
                  left: 0,
                  width: stageW,
                  top: 0,
                  bottom: 0,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: white,
                          child: const ColoredBox(color: kWhite),
                        ),
                      ),
                      Positioned.fill(child: stage),
                    ],
                  ),
                ),
                Positioned(
                  left: stageW,
                  top: 0,
                  bottom: 0,
                  width: 1,
                  child: Opacity(
                    opacity: r,
                    child: const ColoredBox(color: kBlack),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ───────── Phone: an app page ─────────

  Widget _phoneBody(Widget stage) {
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final stageH = (c.maxWidth * 1.28).clamp(380.0, 560.0) + safe.top;
        return AnimatedBuilder(
          animation: _reveal,
          builder: (context, _) {
            final white = _seg(_reveal, 0, 0.4, Curves.easeOut);
            final r = _seg(_reveal, 0.55, 1, Curves.easeOutCubic);
            return Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: white,
                    child: const ColoredBox(color: kWhite),
                  ),
                ),
                Positioned.fill(
                  child: SingleChildScrollView(
                    controller: _pageScroll,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: stageH, child: stage),
                        // The details come up from under the dress.
                        Opacity(
                          opacity: r,
                          child: Transform.translate(
                            offset: Offset(0, 36 * (1 - r)),
                            child: _content(),
                          ),
                        ),
                        SizedBox(height: 92 + safe.bottom),
                      ],
                    ),
                  ),
                ),
                // Back and heart.
                Positioned(
                  top: safe.top + 8,
                  left: 12,
                  right: 12,
                  child: Opacity(
                    opacity: r,
                    child: IgnorePointer(
                      ignoring: r < 0.6,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _RoundButton(
                            icon: Icons.arrow_back,
                            label: 'Back',
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          _HeartRound(_product),
                        ],
                      ),
                    ),
                  ),
                ),
                // The bar that stays at the bottom.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Opacity(
                    opacity: r,
                    child: IgnorePointer(
                      ignoring: r < 0.6,
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          12 + safe.bottom,
                        ),
                        decoration: const BoxDecoration(
                          color: kWhite,
                          border: Border(top: BorderSide(color: kBlack)),
                        ),
                        child: VButton(
                          label: 'Add to cart — ${inr(_product.price)}',
                          onTap: _add,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Where [a] is between [from] and [to] (0 before, 1 after), eased by [curve].
double _seg(
  Animation<double> a,
  double from,
  double to, [
  Curve curve = Curves.linear,
]) => Interval(from, to, curve: curve).transform(a.value);

/// Zooms [child] in close from [origin] (where the dress hung on the banner),
/// around [anchor] (where the dress sits on this stage).
Widget _zoomed({
  required Animation<double> reveal,
  required Offset? origin,
  required Offset anchor,
  required Widget child,
}) {
  final z = _seg(reveal, 0, 0.7, Curves.easeInOutCubic);
  final o = origin ?? anchor;
  final s0 = origin == null ? 0.7 : 0.42;
  final s = s0 + (1 - s0) * z;
  final at = anchor + (o - anchor) * (1 - z);
  // One matrix: the point [anchor] of the child lands on [at], scaled by [s].
  return Transform(
    alignment: Alignment.topLeft,
    transform: Matrix4.identity()
      ..translateByDouble(at.dx, at.dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1)
      ..translateByDouble(-anchor.dx, -anchor.dy, 0, 1),
    child: Opacity(opacity: _seg(reveal, 0, 0.2), child: child),
  );
}

/// One dress, on its own: plain, big and centred (no rope, no hanger).
class _PlainStage extends StatelessWidget {
  const _PlainStage({
    required this.product,
    required this.reveal,
    required this.origin,
    required this.topInset,
  });

  final Product product;
  final Animation<double> reveal;
  final ValueListenable<Offset?> origin;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([reveal, origin]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, c) {
          final h = c.maxHeight - topInset;
          final w = math.min(c.maxWidth * 0.74, (h - 96) / 1.5);
          final anchor = Offset(c.maxWidth / 2, topInset + h / 2);
          return _zoomed(
            reveal: reveal,
            origin: origin.value,
            anchor: anchor,
            child: Padding(
              padding: EdgeInsets.only(top: topInset),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  child: SizedBox(
                    key: ValueKey(product.id),
                    width: w,
                    child: DressView(product, hanger: false, light: true),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The white stage: dresses hang on a rope, the chosen one big in the middle.
/// Drag, wheel, arrow keys, the arrows or the thumbnails move along the rail.
/// On a phone you just swipe.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.controller,
    required this.current,
    required this.wide,
    required this.topInset,
    required this.onPage,
    required this.onGo,
    required this.onJump,
    required this.onWheel,
    required this.thumbsOpen,
    required this.onThumbs,
    required this.reveal,
    required this.origin,
  });

  final Animation<double> reveal;
  final ValueListenable<Offset?> origin;
  final double topInset;
  final bool thumbsOpen;
  final VoidCallback onThumbs;
  final PageController controller;
  final int current;
  final bool wide;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onGo;
  final ValueChanged<int> onJump;
  final void Function(PointerSignalEvent) onWheel;

  static const double _thumbs = 84;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([reveal, origin]),
    builder: (context, _) => _inner(context),
  );

  Widget _inner(BuildContext context) {
    final n = kProducts.length;
    // The thumbnails and their little arrow are for the big screen only.
    final handle = wide ? 34.0 : 0.0;
    return LayoutBuilder(
      builder: (context, c) => TweenAnimationBuilder<double>(
        tween: Tween(end: thumbsOpen && wide ? _thumbs : 0.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, th, _) {
          final railH = c.maxHeight - handle - th;
          final top = (wide ? 44.0 : 52.0) + topInset;
          final w = math.min(
            c.maxWidth * (wide ? 0.62 : 0.72) * 0.92,
            (railH - top - (wide ? 28 : 36)) / 1.75,
          );

          // The dress zooms in close from where it hung on the banner.
          final anchor = Offset(c.maxWidth / 2, top + w * 0.875);
          final ui = _seg(reveal, 0.55, 1, Curves.easeOut);

          return Stack(
            children: [
              Positioned.fill(
                child: _zoomed(
                  reveal: reveal,
                  origin: origin.value,
                  anchor: anchor,
                  child: Stack(
                    children: [
                      // The rope.
                      Positioned(
                        left: 0,
                        right: 0,
                        top:
                            top +
                            w * DressPainter.ringY -
                            HangerRail.heightFor(w / 200) / 2,
                        child: HangerRail(scale: w / 200),
                      ),
                      // The dresses.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: railH,
                        child: Listener(
                          onPointerSignal: onWheel,
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(
                              dragDevices: PointerDeviceKind.values.toSet(),
                            ),
                            child: PageView.builder(
                              controller: controller,
                              onPageChanged: onPage,
                              itemBuilder: (context, i) {
                                final p = kProducts[i % n];
                                return AnimatedBuilder(
                                  animation: Listenable.merge([
                                    controller,
                                    reveal,
                                  ]),
                                  builder: (context, _) {
                                    final page =
                                        controller.hasClients &&
                                            controller.position.haveDimensions
                                        ? controller.page ?? current.toDouble()
                                        : current.toDouble();
                                    final d = (page - i).abs().clamp(0.0, 1.0);
                                    return Opacity(
                                      opacity:
                                          (1 - 0.6 * d) * (d == 0 ? 1 : ui),
                                      child: Transform.scale(
                                        scale: 1 - 0.24 * d,
                                        alignment: Alignment.topCenter,
                                        origin: Offset(
                                          0,
                                          top + w * DressPainter.ringY,
                                        ),
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onTap: i == current
                                              ? null
                                              : () => onGo(i),
                                          child: Padding(
                                            padding: EdgeInsets.only(top: top),
                                            child: Align(
                                              alignment: Alignment.topCenter,
                                              child: SwayingDress(p, width: w),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: ui,
                  child: IgnorePointer(
                    ignoring: ui < 0.6,
                    child: Stack(
                      children: [
                        if (wide) ...[
                          for (final left in [true, false])
                            Positioned(
                              left: left ? 12 : null,
                              right: left ? null : 12,
                              top: railH * 0.42,
                              child: _Arrow(
                                left: left,
                                onTap: () => onGo(current + (left ? -1 : 1)),
                              ),
                            ),
                          Positioned(
                            left: 20,
                            top: 16,
                            child: Text(
                              'DRAG · SCROLL · ← →',
                              style: mono(size: 11, color: kMute, spacing: 0.1),
                            ),
                          ),
                          // Thumbnails.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: handle,
                            height: th,
                            child: ClipRect(
                              child: OverflowBox(
                                alignment: Alignment.topCenter,
                                minHeight: _thumbs,
                                maxHeight: _thumbs,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      top: BorderSide(color: kHair),
                                    ),
                                  ),
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    itemCount: n,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (context, i) {
                                      final on = i == current % n;
                                      return Hoverable(
                                        onTap: () => onJump(i),
                                        semanticLabel:
                                            'Show ${kProducts[i].name}',
                                        builder: (_, active) =>
                                            AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              width: 46,
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: on || active
                                                    ? kSoft
                                                    : kWhite,
                                                border: Border.all(
                                                  color: on ? kBlack : kHair,
                                                ),
                                              ),
                                              child: DressView(
                                                kProducts[i],
                                                hanger: false,
                                              ),
                                            ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // The little up arrow: show or hide the thumbnails.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: handle,
                            child: Hoverable(
                              onTap: onThumbs,
                              focusable: false,
                              semanticLabel: thumbsOpen
                                  ? 'Hide all dresses'
                                  : 'Show all dresses',
                              builder: (_, active) => ColoredBox(
                                color: active ? kSoft : kWhite,
                                child: Center(
                                  child: AnimatedRotation(
                                    turns: thumbsOpen ? 0.5 : 0,
                                    duration: const Duration(milliseconds: 260),
                                    child: const Icon(
                                      Icons.keyboard_arrow_up,
                                      size: 24,
                                      color: kBlack,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ] else
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Center(
                              child: Text(
                                '← SWIPE FOR MORE DRESSES →',
                                style: mono(
                                  size: 10,
                                  color: kMute,
                                  spacing: 0.1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.left, required this.onTap});

  final bool left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      focusable: false,
      semanticLabel: left ? 'Previous dress' : 'Next dress',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? kBlack : kWhite,
          border: Border.all(color: kBlack),
        ),
        child: Icon(
          left ? Icons.arrow_back : Icons.arrow_forward,
          size: 20,
          color: active ? kWhite : kBlack,
        ),
      ),
    );
  }
}

/// A round white button with an icon (the phone's back button).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      focusable: false,
      semanticLabel: label,
      builder: (_, active) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? kBlack : kWhite,
          border: Border.all(color: kBlack),
        ),
        child: Icon(icon, size: 22, color: active ? kWhite : kBlack),
      ),
    );
  }
}

/// The wishlist heart in a round white button.
class _HeartRound extends StatelessWidget {
  const _HeartRound(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kWhite,
        border: Border.all(color: kBlack),
      ),
      child: Center(child: HeartButton(product, size: 22)),
    );
  }
}

/// "You may also like": related dresses, a row that scrolls sideways.
class _Related extends StatelessWidget {
  const _Related({
    required this.product,
    required this.pad,
    required this.onPick,
  });

  final Product product;
  final double pad;
  final void Function(Product) onPick;

  @override
  Widget build(BuildContext context) {
    final related = relatedTo(product);
    if (related.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 30, bottom: 40),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: kBlack)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('RELATED DRESSES', style: mono(color: kMute)),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: Text(
                    'YOU MAY\nALSO LIKE',
                    style: display(34, spacing: -0.04, height: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          ProductStrip(
            key: ValueKey('related-${product.id}'),
            products: related,
            padding: pad,
            onPick: onPick,
          ),
        ],
      ),
    );
  }
}

/// Everything about the dress on show: shop, price, colour, size, hold it,
/// details, shop details.
class _Details extends StatelessWidget {
  const _Details({
    required this.product,
    required this.wide,
    required this.size,
    required this.onSize,
    required this.colour,
    required this.onColour,
    required this.onAdd,
  });

  final Product product;
  final bool wide;
  final String size;
  final ValueChanged<String> onSize;
  final String colour;
  final ValueChanged<String> onColour;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final shop = p.shop;
    final onRail = kProducts.where((x) => x.shop.id == shop.id).length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        wide ? 40 : 20,
        wide ? 40 : 22,
        wide ? 40 : 20,
        wide ? 24 : 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (wide) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${p.toneLabel} dress'.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mono(),
                  ),
                ),
                HeartButton(p, size: 24),
                const SizedBox(width: 10),
                Hoverable(
                  onTap: () => Navigator.of(context).maybePop(),
                  semanticLabel: 'Close',
                  builder: (_, active) => Text(
                    'CLOSE ✕',
                    style: mono(weight: FontWeight.w600).copyWith(
                      decoration: TextDecoration.underline,
                      decorationThickness: active ? 2 : 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: kBlack)),
            child: Text(
              'SOLD BY ${shop.name}'.toUpperCase(),
              style: mono(size: 11, weight: FontWeight.w700, spacing: 0.1),
            ),
          ),
          const SizedBox(height: 16),
          Text(p.name.toUpperCase(), style: display(wide ? 50 : 38)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PriceLine(p, size: 22),
              if (p.onOffer) Tag('${p.offerPercent}% OFF'),
              if (p.trending) Tag('▲ TRENDING', outline: true),
            ],
          ),
          if (p.onOffer) ...[
            const SizedBox(height: 6),
            Text(
              'YOU SAVE ${inr(p.saving)}',
              style: mono(size: 11, weight: FontWeight.w700, spacing: 0.1),
            ),
          ],
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              p.note,
              style: const TextStyle(color: kMute, fontSize: 15, height: 1.45),
            ),
          ),
          const SizedBox(height: 26),
          Text('COLOUR — ${colour.toUpperCase()}', style: mono()),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in p.colours)
                Hoverable(
                  onTap: () => onColour(c.name),
                  semanticLabel:
                      'Colour ${c.name}${colour == c.name ? ', selected' : ''}',
                  builder: (_, active) => AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: kBlack,
                        width: colour == c.name ? 2 : (active ? 1.5 : 1),
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.color,
                        border: Border.all(color: kHair),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (colour != p.colours.first.name) ...[
            const SizedBox(height: 8),
            Text(
              'Photo shows ${p.colours.first.name}. Ask ${shop.name} to show you $colour.'
                  .toUpperCase(),
              style: mono(size: 11, color: kMute, spacing: 0.08),
            ),
          ],
          const SizedBox(height: 24),
          Text('SIZE', style: mono()),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in p.sizes)
                Hoverable(
                  onTap: () => onSize(s),
                  semanticLabel: 'Size $s${size == s ? ', selected' : ''}',
                  builder: (_, active) => AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: size == s ? kBlack : (active ? kSoft : kWhite),
                      border: Border.all(color: kBlack),
                    ),
                    child: Text(
                      s,
                      style: mono(
                        size: 14,
                        weight: FontWeight.w700,
                        spacing: 0.02,
                      ).copyWith(color: size == s ? kWhite : kBlack),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          // Her fit: the size to take, and how it sits on her.
          FitBox(product: p, size: size, onUseSize: onSize),
          const SizedBox(height: 16),
          // Hold it: ring the shop and they set it aside.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              border: Border.all(color: kBlack),
              color: kSoft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HOLD THIS DRESS', style: mono(weight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  'Call ${shop.name} and they will keep it aside for you. Try it on in the shop and pay there.',
                  style: const TextStyle(
                    color: kMute,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                VButton(
                  label: 'Call to hold — ${shop.phone}',
                  onTap: () => callShop(context, shop),
                ),
                const SizedBox(height: 12),
                Text(
                  'TELL THEM: ${p.styleNo} · ${p.name} · $colour · SIZE $size'
                      .toUpperCase(),
                  style: mono(size: 11, spacing: 0.08),
                ),
                const SizedBox(height: 2),
                Text(
                  '${kShopHours.toUpperCase()} · ${shop.location.toUpperCase()}',
                  style: mono(size: 11, color: kMute, spacing: 0.08),
                ),
              ],
            ),
          ),
          if (wide) ...[
            const SizedBox(height: 12),
            VButton(
              label: 'Add to cart — ${inr(p.price)}',
              onTap: onAdd,
              inverted: true,
            ),
          ],
          const SizedBox(height: 30),
          Text('DRESS DETAILS', style: mono(weight: FontWeight.w700)),
          const SizedBox(height: 6),
          _Spec('Colours', p.colours.map((c) => c.name).join(' · ')),
          _Spec('Fabric', p.fabric),
          _Spec('Fit', p.fit),
          _Spec('Sizes', p.sizes.join(' · ')),
          _Spec('Care', 'Gentle wash, hang dry'),
          _Spec('Style no.', p.styleNo),
          const SizedBox(height: 26),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(border: Border.all(color: kBlack)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ABOUT THE SHOP', style: mono(size: 11, color: kMute)),
                const SizedBox(height: 8),
                Text(
                  shop.name.toUpperCase(),
                  style: display(26, spacing: -0.02, height: 1.05),
                ),
                const SizedBox(height: 6),
                Text(
                  shop.tagline,
                  style: const TextStyle(
                    color: kMute,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                _Spec('Location', shop.location),
                _Spec('Phone', shop.phone),
                _Spec('Hours', kShopHours),
                _Spec('Since', '${shop.since}'),
                _Spec('Speciality', shop.speciality),
                _Spec(
                  'On the rail',
                  '$onRail ${onRail == 1 ? 'dress' : 'dresses'}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'PRICE AS IN THE SHOP · PAY WHEN YOU COLLECT',
            style: mono(size: 11, color: kMute, spacing: 0.08),
          ),
        ],
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kHair)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label.toUpperCase(),
              style: mono(size: 11, color: kMute, spacing: 0.1),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
