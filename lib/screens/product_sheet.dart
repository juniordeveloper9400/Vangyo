import 'dart:math' as math;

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

/// Opens the dress window: the chosen dress zooms in on a white page with its
/// details, and you can scroll on to the other dresses without closing it.
/// A big dialog on wide screens, a bottom sheet on narrow ones.
Future<void> showProductSheet(
  BuildContext context,
  Product product, {
  Offset? origin,
  VoidCallback? onViewBag,
}) {
  final wide = MediaQuery.sizeOf(context).width >= 800;
  final viewer = DressViewer(initial: product, wide: wide, onViewBag: onViewBag);

  if (wide) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: kBlack.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 480),
      // Zoom in from the dress you tapped on the banner; zoom back out onto it
      // when closed.
      transitionBuilder: (context, anim, _, child) {
        final closing = anim.status == AnimationStatus.reverse;
        final t = (closing ? Curves.easeInCubic : Curves.easeOutCubic).transform(anim.value);
        return Opacity(
          opacity: (anim.value * 1.8).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.08 + 0.92 * t,
            origin: origin,
            alignment: origin == null ? Alignment.center : null,
            child: child,
          ),
        );
      },
      pageBuilder: (context, _, _) {
        final h = math.min(740.0, MediaQuery.sizeOf(context).height - 48);
        return SafeArea(
          child: Center(
            child: Material(
              color: kWhite,
              shape: const RoundedRectangleBorder(side: BorderSide(color: kBlack)),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: math.min(1180.0, MediaQuery.sizeOf(context).width - 32),
                height: h,
                child: viewer,
              ),
            ),
          ),
        );
      },
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kWhite,
    barrierColor: kBlack.withValues(alpha: 0.78),
    builder: (_) => viewer,
  );
}

class DressViewer extends StatefulWidget {
  const DressViewer({super.key, required this.initial, required this.wide, this.onViewBag});

  final Product initial;
  final bool wide;
  final VoidCallback? onViewBag;

  @override
  State<DressViewer> createState() => _DressViewerState();
}

class _DressViewerState extends State<DressViewer> {
  static final int _n = kProducts.length;

  // The pages repeat forever, so you can keep scrolling round the rail.
  late final int _start = _n * 500 + kProducts.indexOf(widget.initial);
  late int _abs = _start;
  late final PageController _pc = PageController(
    initialPage: _start,
    viewportFraction: widget.wide ? 0.62 : 0.72,
  );
  String _size = 'M';
  int _lastWheelMs = 0;

  Product get _product => kProducts[_abs % _n];

  @override
  void dispose() {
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
    bag.add(p, _size);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${p.name} ($_size) added to bag'.toUpperCase()),
          duration: const Duration(seconds: 3),
          action: widget.onViewBag == null
              ? null
              : SnackBarAction(label: 'VIEW BAG', onPressed: widget.onViewBag!),
        ),
      );
  }

  void _onWheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final d = e.scrollDelta.dx.abs() > e.scrollDelta.dy.abs() ? e.scrollDelta.dx : e.scrollDelta.dy;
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
      onPage: (i) => setState(() => _abs = i),
      onGo: _go,
      onJump: _jumpTo,
      onWheel: _onWheel,
    );

    final details = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      child: _Details(
        key: ValueKey(_product.id),
        product: _product,
        wide: widget.wide,
        size: _size,
        onSize: (s) => setState(() => _size = s),
        onAdd: _add,
      ),
    );

    final body = widget.wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 11, child: stage),
              Container(width: 1, color: kBlack),
              Expanded(flex: 10, child: SingleChildScrollView(child: details)),
            ],
          )
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [SizedBox(height: 540, child: stage), Container(height: 1, color: kBlack), details],
            ),
          );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(_abs + 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(_abs - 1),
      },
      child: Focus(autofocus: true, child: ColoredBox(color: kWhite, child: body)),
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
  });

  final PageController controller;
  final int current;
  final bool wide;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onGo;
  final ValueChanged<int> onJump;
  final void Function(PointerSignalEvent) onWheel;

  static const double _thumbs = 84;

  @override
  Widget build(BuildContext context) {
    final n = kProducts.length;
    return LayoutBuilder(builder: (context, c) {
      final railH = c.maxHeight - _thumbs;
      const top = 44.0;
      final w = math.min(c.maxWidth * (wide ? 0.62 : 0.72) * 0.92, (railH - top - 28) / 1.75);

      return Stack(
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
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1),
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              builder: (context, z, child) => Opacity(
                opacity: (z * 2 - 1).clamp(0.0, 1.0),
                child: Transform.scale(scale: z, alignment: Alignment.topCenter, child: child),
              ),
              child: Listener(
                onPointerSignal: onWheel,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                  child: PageView.builder(
                    controller: controller,
                    onPageChanged: onPage,
                    itemBuilder: (context, i) {
                      final p = kProducts[i % n];
                      return AnimatedBuilder(
                        animation: controller,
                        builder: (context, _) {
                          final page = controller.hasClients && controller.position.haveDimensions
                              ? controller.page ?? current.toDouble()
                              : current.toDouble();
                          final d = (page - i).abs().clamp(0.0, 1.0);
                          return Opacity(
                            opacity: 1 - 0.6 * d,
                            child: Transform.scale(
                              scale: 1 - 0.24 * d,
                              alignment: Alignment.topCenter,
                              origin: Offset(0, top + w * DressPainter.ringY),
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: i == current ? null : () => onGo(i),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: top),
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
          ),
          // Arrows.
          for (final left in [true, false])
            Positioned(
              left: left ? 12 : null,
              right: left ? null : 12,
              top: railH * 0.42,
              child: _Arrow(left: left, onTap: () => onGo(current + (left ? -1 : 1))),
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
            bottom: 0,
            height: _thumbs,
            child: DecoratedBox(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: kHair))),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                itemCount: n,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final on = i == current % n;
                  return Hoverable(
                    onTap: () => onJump(i),
                    semanticLabel: 'Show ${kProducts[i].name}',
                    builder: (_, active) => AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 46,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: on || active ? kSoft : kWhite,
                        border: Border.all(color: on ? kBlack : kHair),
                      ),
                      child: DressView(kProducts[i], hanger: false),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      );
    });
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
        child: Icon(left ? Icons.arrow_back : Icons.arrow_forward, size: 20, color: active ? kWhite : kBlack),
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
    required this.onAdd,
  });

  final Product product;
  final bool wide;
  final String size;
  final ValueChanged<String> onSize;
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
            child: Text('SOLD BY ${shop.name}'.toUpperCase(), style: mono(size: 11, weight: FontWeight.w700, spacing: 0.1)),
          ),
          const SizedBox(height: 16),
          Text(p.name.toUpperCase(), style: display(wide ? 50 : 40)),
          const SizedBox(height: 14),
          Text(inr(p.price), style: mono(size: 22, weight: FontWeight.w600, spacing: 0.02)),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(p.note, style: const TextStyle(color: kMute, fontSize: 15, height: 1.45)),
          ),
          const SizedBox(height: 26),
          Text('SIZE', style: mono()),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in kSizes)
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
                      style: mono(size: 14, weight: FontWeight.w700, spacing: 0.02)
                          .copyWith(color: size == s ? kWhite : kBlack),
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
            decoration: BoxDecoration(border: Border.all(color: kBlack), color: kSoft),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HOLD THIS DRESS', style: mono(weight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  'Call ${shop.name} and they will keep it aside for you. Try it on in the shop and pay there.',
                  style: const TextStyle(color: kMute, fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 14),
                VButton(label: 'Call to hold — ${shop.phone}', onTap: () => callShop(context, shop)),
                const SizedBox(height: 12),
                Text('TELL THEM: ${p.styleNo} · ${p.name} · SIZE $size'.toUpperCase(), style: mono(size: 11, spacing: 0.08)),
                const SizedBox(height: 2),
                Text('${kShopHours.toUpperCase()} · ${shop.location.toUpperCase()}', style: mono(size: 11, color: kMute, spacing: 0.08)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          VButton(label: 'Add to bag — ${inr(p.price)}', onTap: onAdd, inverted: true),
          const SizedBox(height: 30),
          Text('DRESS DETAILS', style: mono(weight: FontWeight.w700)),
          const SizedBox(height: 6),
          _Spec('Colour', p.toneLabel),
          _Spec('Fabric', p.fabric),
          _Spec('Fit', p.fit),
          _Spec('Sizes', '${kSizes.first} – ${kSizes.last}'),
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
                Text(shop.name.toUpperCase(), style: display(26, spacing: -0.02, height: 1.05)),
                const SizedBox(height: 6),
                Text(shop.tagline, style: const TextStyle(color: kMute, fontSize: 14, height: 1.4)),
                const SizedBox(height: 10),
                _Spec('Location', shop.location),
                _Spec('Phone', shop.phone),
                _Spec('Hours', kShopHours),
                _Spec('Since', '${shop.since}'),
                _Spec('Speciality', shop.speciality),
                _Spec('On the rail', '$onRail ${onRail == 1 ? 'dress' : 'dresses'}'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('PRICE AS IN THE SHOP · PAY WHEN YOU COLLECT', style: mono(size: 11, color: kMute, spacing: 0.08)),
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
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kHair))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 104, child: Text(label.toUpperCase(), style: mono(size: 11, color: kMute, spacing: 0.1))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3))),
        ],
      ),
    );
  }
}
