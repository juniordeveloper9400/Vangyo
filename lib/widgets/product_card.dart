import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/bag.dart';
import '../data/my_fit.dart';
import '../data/products.dart';
import '../data/wishlist.dart';
import '../theme.dart';
import 'common.dart';
import 'dress.dart';

/// One cell of the dress grid (two to a row).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.index,
    required this.cols,
    required this.onTap,
    this.showTrend = true,
  });

  final Product product;
  final int index;
  final int cols;
  final VoidCallback onTap;

  /// Show the TRENDING tag (off on the Trending page, where every dress is).
  final bool showTrend;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: kBlack);
    final border = Border(
      top: index < cols ? line : BorderSide.none,
      left: index % cols == 0 ? line : BorderSide.none,
      right: line,
      bottom: line,
    );

    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < 260;
        return Reveal(
          delay: Duration(milliseconds: 70 * (index % cols)),
          child: Hoverable(
            onTap: onTap,
            semanticLabel:
                '${product.name}, ${inr(product.price)}'
                '${product.onOffer ? ', ${product.offerPercent} percent off' : ''}'
                '${showTrend && product.trending ? ', trending' : ''}'
                ', ${product.toneLabel}, ${product.shop.name}',
            builder: (context, active) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: compact
                  ? const EdgeInsets.fromLTRB(12, 12, 12, 14)
                  : const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: active ? kBlack : kWhite,
                border: border,
              ),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: TextStyle(color: active ? kWhite : kBlack),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (product.onOffer)
                                Tag(
                                  compact
                                      ? '−${product.offerPercent}%'
                                      : '${product.offerPercent}% OFF',
                                  inverted: active,
                                ),
                              if (showTrend && product.trending)
                                Tag(
                                  compact ? '▲' : '▲ TRENDING',
                                  inverted: active,
                                  outline: true,
                                ),
                              // The size that suits her, once we know it.
                              ListenableBuilder(
                                listenable: auth,
                                builder: (_, _) {
                                  final f = myFitFor(product);
                                  if (f == null || !f.fits) {
                                    return const SizedBox.shrink();
                                  }
                                  return Tag(
                                    compact ? f.size : 'FITS YOU · ${f.size}',
                                    inverted: active,
                                    outline: true,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        ListenableBuilder(
                          listenable: bag,
                          builder: (_, _) => bag.contains(product)
                              ? Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Icon(
                                    Icons.shopping_cart,
                                    size: 15,
                                    semanticLabel: 'In your cart',
                                    color: active ? kWhite : kBlack,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        HeartButton(product, color: active ? kWhite : kBlack),
                      ],
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: compact ? 6 : 8,
                        ),
                        child: Center(
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            offset: active
                                ? const Offset(0, -0.04)
                                : Offset.zero,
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
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      PriceLine(product, size: 12),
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
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          PriceLine(product, size: 15),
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
                                '${product.shop.name} · ${product.toneLabel}'
                                    .toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: mono(size: 11, spacing: 0.1),
                              ),
                            ),
                            Text(
                              active ? 'PICK →' : '',
                              style: mono(size: 11, spacing: 0.1),
                            ),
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
      },
    );
  }
}

/// The price, with the old price struck through when the dress is on offer.
class PriceLine extends StatelessWidget {
  const PriceLine(this.product, {super.key, this.size = 15, this.color});

  final Product product;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = mono(
      size: size,
      weight: FontWeight.w600,
      spacing: 0,
      color: color,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: inr(product.price)),
          if (product.onOffer)
            TextSpan(
              text: '  ${inr(product.mrp!)}',
              style: base.copyWith(
                fontSize: size * 0.82,
                fontWeight: FontWeight.w400,
                decoration: TextDecoration.lineThrough,
                decorationThickness: 1.5,
              ),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A little label: solid black, or outlined. [inverted] flips it for use on a
/// black background (a hovered card).
class Tag extends StatelessWidget {
  const Tag(
    this.label, {
    super.key,
    this.inverted = false,
    this.outline = false,
  });

  final String label;
  final bool inverted;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final fg = inverted ? kWhite : kBlack;
    final bg = inverted ? kBlack : kWhite;
    final filled = !outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? fg : bg,
        border: Border.all(color: fg),
      ),
      child: Text(
        label,
        style: mono(
          size: 10,
          weight: FontWeight.w700,
          spacing: 0.08,
          color: filled ? bg : fg,
        ),
      ),
    );
  }
}

/// The heart that saves a dress to the wishlist. Taps on it do not open the dress.
class HeartButton extends StatelessWidget {
  const HeartButton(
    this.product, {
    super.key,
    this.color = kBlack,
    this.size = 22,
  });

  final Product product;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: wishlist,
      builder: (context, _) {
        final saved = wishlist.has(product);
        return Semantics(
          button: true,
          label: saved
              ? 'Remove ${product.name} from wishlist'
              : 'Save ${product.name} to wishlist',
          excludeSemantics: true,
          onTap: () => wishlist.toggle(product),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => wishlist.toggle(product),
              child: SizedBox(
                width: size + 14,
                height: size + 14,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      key: ValueKey(saved),
                      size: size,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
