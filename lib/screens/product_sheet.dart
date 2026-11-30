import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/bag.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/call.dart';
import '../widgets/common.dart';
import '../widgets/dress.dart';

/// Opens the dress window: the chosen dress zooms in on a white page with its
/// details, and you can scroll on to the other dresses without closing it.
/// A big dialog on wide screens, a bottom sheet on narrow ones.
Future<void> showProductSheet(
  BuildContext context,
  Product product, {
  Offset? origin,
  VoidCallback? onViewBag,

  /// Called as the window starts closing, with the dress that is on show by
  /// then (it may not be the one that was tapped). Returns where that dress
  /// will hang on the banner, so the zoom-out can land on it.
  Offset? Function(Product current)? onClosing,
}) {
  final wide = MediaQuery.sizeOf(context).width >= 800;

  if (wide) {
    // No separate window: the page behind turns white while the dress you
    // tapped zooms in close, and the details come out from behind it. Closing
    // takes the letters away first, then zooms back out onto the rail.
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
            wide: true,
            onViewBag: onViewBag,
            reveal: anim,
            origin: origin,
            onClosing: onClosing,
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kWhite,
    barrierColor: kBlack.withValues(alpha: 0.78),
    builder: (_) => DressViewer(
      initial: product,
      wide: false,
      onViewBag: onViewBag,
      onClosing: onClosing,
    ),
  );
}

class DressViewer extends StatefulWidget {
  const DressViewer({
    super.key,
    required this.initial,
    required this.wide,
    this.onViewBag,
    this.reveal,
    this.origin,
    this.onClosing,
  });

  final Product initial;
  final bool wide;
  final VoidCallback? onViewBag;

  /// The dialog's open/close animation (null in a bottom sheet): the details
  /// fade in with it.
  final Animation<double>? reveal;

  /// Where the dress hung on the banner: the zoom starts there.
  final Offset? origin;

  /// See [showProductSheet].
  final Offset? Function(Product current)? onClosing;

  @override
  State<DressViewer> createState() => _DressViewerState();
}

class _DressViewerState extends State<DressViewer> {
  static final int _n = kProducts.length;

  // The pages repeat forever, so you can keep scrolling round the rail.
  // Where the dress on show will hang on the banner (the zoom-out lands there).
  late final ValueNotifier<Offset?> _origin = ValueNotifier(widget.origin);
  bool _closingSent = false;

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

  late final int _start = _n * 500 + kProducts.indexOf(widget.initial);
  late int _abs = _start;
  late final PageController _pc = PageController(
    initialPage: _start,
    viewportFraction: widget.wide ? 0.62 : 0.72,
  );
  String _size = 'M';
  String? _colour;
  bool _thumbsOpen = false;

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
  int _lastWheelMs = 0;

  Product get _product => kProducts[_abs % _n];

  Animation<double> get _reveal => widget.reveal ?? kAlwaysCompleteAnimation;

  @override
  void dispose() {
    widget.reveal?.removeStatusListener(_revealStatus);
    // A bottom sheet has no close animation: tell the banner now.
    if (widget.reveal == null) _closing();
    _origin.dispose();
    _pc.dispose();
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

  void _add() {
    final messenger = ScaffoldMessenger.of(context);
    final p = _product;
    bag.add(p, _sizeNow, _colourNow);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${p.name} ($_colourNow, $_sizeNow) added to bag'.toUpperCase(),
          ),
          duration: const Duration(seconds: 3),
          action: widget.onViewBag == null
              ? null
              : SnackBarAction(label: 'VIEW BAG', onPressed: widget.onViewBag!),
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

  @override
  Widget build(BuildContext context) {
    final stage = _Stage(
      controller: _pc,
      current: _abs,
      wide: widget.wide,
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
    );

    final details = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, anim) =>
          FadeTransition(opacity: anim, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      child: _Details(
        key: ValueKey(_product.id),
        product: _product,
        wide: widget.wide,
        size: _sizeNow,
        onSize: (s) => setState(() => _size = s),
        colour: _colourNow,
        onColour: (c) => setState(() => _colour = c),
        onAdd: _add,
      ),
    );

    final Widget body;
    if (widget.wide) {
      body = LayoutBuilder(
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
                        child: LayoutBuilder(
                          builder: (context, dc) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: dc.maxHeight,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: details,
                              ),
                            ),
                          ),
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
    } else {
      body = SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 540, child: stage),
            Container(height: 1, color: kBlack),
            details,
          ],
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _go(_abs + 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _go(_abs - 1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: widget.wide ? body : ColoredBox(color: kWhite, child: body),
      ),
    );
  }
}

/// The white stage: dresses hang on a rope, the chosen one big in the middle.
/// Drag, wheel, arrow keys, the arrows or the thumbnails move along the rail.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.controller,
    required this.current,
    required this.wide,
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
  static const double _handle = 34;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([reveal, origin]),
    builder: (context, _) => _inner(context),
  );

  Widget _inner(BuildContext context) {
    final n = kProducts.length;
    return LayoutBuilder(
      builder: (context, c) => TweenAnimationBuilder<double>(
        tween: Tween(end: thumbsOpen ? _thumbs : 0.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, th, _) {
          final railH = c.maxHeight - _handle - th;
          const top = 44.0;
          final w = math.min(
            c.maxWidth * (wide ? 0.62 : 0.72) * 0.92,
            (railH - top - 28) / 1.75,
          );

          // The dress zooms in close from where it hung on the banner.
          final z = _seg(reveal, 0, 0.7, Curves.easeInOutCubic);
          final a = Offset(c.maxWidth / 2, top + w * 0.875);
          final o = origin.value ?? a;
          final s0 = origin.value == null ? 0.7 : 0.42;
          Widget zoomed(Widget child) => Transform.translate(
            offset: (o - a) * (1 - z),
            child: Transform.scale(
              scale: s0 + (1 - s0) * z,
              origin: a,
              child: Opacity(opacity: _seg(reveal, 0, 0.2), child: child),
            ),
          );
          final ui = _seg(reveal, 0.55, 1, Curves.easeOut);

          return Stack(
            children: [
              Positioned.fill(
                child: zoomed(
                  Stack(
                    children: [
                      // The rope.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: top + w * DressPainter.ringY - 1.25,
                        height: 2.5,
                        child: const ColoredBox(color: kBlack),
                      ),
                      // The dresses: zoom in when the window opens.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: railH,
                        child: Opacity(
                          opacity: 1,
                          child: Listener(
                            onPointerSignal: onWheel,
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context)
                                  .copyWith(
                                    dragDevices: PointerDeviceKind.values
                                        .toSet(),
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
                                          ? controller.page ??
                                                current.toDouble()
                                          : current.toDouble();
                                      final d = (page - i).abs().clamp(
                                        0.0,
                                        1.0,
                                      );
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
                                            behavior:
                                                HitTestBehavior.translucent,
                                            onTap: i == current
                                                ? null
                                                : () => onGo(i),
                                            child: Padding(
                                              padding: const EdgeInsets.only(
                                                top: top,
                                              ),
                                              child: Align(
                                                alignment: Alignment.topCenter,
                                                child: SwayingDress(
                                                  p,
                                                  width: w,
                                                ),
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
                        // Arrows.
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
                        // Counter.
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
                          bottom: _handle,
                          height: th,
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: Alignment.topCenter,
                              minHeight: _thumbs,
                              maxHeight: _thumbs,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(top: BorderSide(color: kHair)),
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
                                      builder: (_, active) => AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        width: 46,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: on || active ? kSoft : kWhite,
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
                        // The little up arrow: show or hide the dress thumbnails.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: _handle,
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

/// Where [a] is between [from] and [to] (0 before, 1 after), eased by [curve].
double _seg(
  Animation<double> a,
  double from,
  double to, [
  Curve curve = Curves.linear,
]) => Interval(from, to, curve: curve).transform(a.value);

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

/// Everything about the dress on show: shop, price, size, details, shop details.
class _Details extends StatelessWidget {
  const _Details({
    super.key,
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
    final number = (kProducts.indexOf(p) + 1).toString().padLeft(2, '0');
    final total = kProducts.length.toString().padLeft(2, '0');
    final onRail = kProducts.where((x) => x.shop.id == shop.id).length;

    return Padding(
      padding: EdgeInsets.all(wide ? 40 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'NO. $number / $total — ${p.toneLabel} dress'.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mono(),
                ),
              ),
              const SizedBox(width: 12),
              Hoverable(
                onTap: () => Navigator.of(context).pop(),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: kBlack)),
            child: Text(
              'SOLD BY ${shop.name}'.toUpperCase(),
              style: mono(size: 11, weight: FontWeight.w700, spacing: 0.1),
            ),
          ),
          const SizedBox(height: 16),
          Text(p.name.toUpperCase(), style: display(wide ? 50 : 40)),
          const SizedBox(height: 14),
          Text(
            inr(p.price),
            style: mono(size: 22, weight: FontWeight.w600, spacing: 0.02),
          ),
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
          const SizedBox(height: 12),
          VButton(
            label: 'Add to bag — ${inr(p.price)}',
            onTap: onAdd,
            inverted: true,
          ),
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
