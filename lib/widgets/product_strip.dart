import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/products.dart';
import '../theme.dart';
import 'product_card.dart';

/// A row of dresses that scrolls sideways: drag it, use the arrows or the
/// mouse wheel.
class ProductStrip extends StatefulWidget {
  const ProductStrip({
    super.key,
    required this.products,
    required this.onPick,
    required this.padding,
    this.onDark = false,
    this.showTrend = true,
    this.controller,
  });

  final List<Product> products;
  final void Function(Product) onPick;
  final double padding; // the page's side padding, so the strip lines up
  final bool onDark;
  final bool showTrend;
  final ScrollController? controller;

  @override
  State<ProductStrip> createState() => _ProductStripState();
}

class _ProductStripState extends State<ProductStrip> {
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardW = width < 520 ? 236.0 : 290.0;
    final cardH = cardW / (width < 520 ? 0.62 : 0.74);

    return SizedBox(
      height: cardH,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
          scrollbars: false,
        ),
        child: ListView.builder(
          controller: widget.controller,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: widget.padding),
          itemCount: widget.products.length,
          itemBuilder: (context, i) {
            final p = widget.products[i];
            return SizedBox(
              width: cardW,
              child: ProductCard(
                key: ValueKey('strip-${p.id}'),
                product: p,
                index: i,
                cols: 1000, // one long row: only the first card has a left edge
                showTrend: widget.showTrend,
                onTap: () => widget.onPick(p),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A section title with an optional pair of arrows that scroll [strip].
class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this.kicker,
    required this.title,
    required this.action,
    this.onDark = false,
    this.scroll,
  });

  final String kicker;
  final String title;
  final Widget action;
  final bool onDark;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final fg = onDark ? kWhite : kBlack;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 18,
      spacing: 20,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(kicker, style: mono(color: onDark ? kDim : kMute)),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                title,
                style: display(
                  (width * 0.07).clamp(36.0, 80.0),
                  color: fg,
                  spacing: -0.04,
                  height: 0.92,
                ),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (scroll != null) ...[
              _Arrow(Icons.arrow_back, 'Scroll left', -1, scroll!, onDark),
              const SizedBox(width: 8),
              _Arrow(Icons.arrow_forward, 'Scroll right', 1, scroll!, onDark),
              const SizedBox(width: 16),
            ],
            action,
          ],
        ),
      ],
    );
  }
}

class _Arrow extends StatefulWidget {
  const _Arrow(this.icon, this.label, this.dir, this.scroll, this.onDark);

  final IconData icon;
  final String label;
  final int dir;
  final ScrollController scroll;
  final bool onDark;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.onDark ? kWhite : kBlack;
    final bg = widget.onDark ? kBlack : kWhite;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _go,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _go,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _hover ? fg : bg,
              border: Border.all(color: fg),
            ),
            child: Icon(widget.icon, size: 20, color: _hover ? bg : fg),
          ),
        ),
      ),
    );
  }

  void _go() {
    final c = widget.scroll;
    if (!c.hasClients) return;
    final step = c.position.viewportDimension * 0.8 * widget.dir;
    c.animateTo(
      (c.offset + step).clamp(0.0, c.position.maxScrollExtent),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }
}
