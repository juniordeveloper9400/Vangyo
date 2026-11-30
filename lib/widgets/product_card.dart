import 'package:flutter/material.dart';

import '../data/bag.dart';
import '../data/products.dart';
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

    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < 260;
        return Reveal(
          delay: Duration(milliseconds: 70 * (index % cols)),
          child: Hoverable(
            onTap: onTap,
            semanticLabel:
                '${product.name}, ${inr(product.price)}, ${product.toneLabel}, ${product.shop.name}',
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
                        Text(
                          number.toString().padLeft(2, '0'),
                          style: mono(size: 11),
                        ),
                        ListenableBuilder(
                          listenable: bag,
                          builder: (_, _) => Text(
                            bag.contains(product) ? '✓ IN BAG' : '',
                            style: mono(size: 11),
                          ),
                        ),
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
                      Text(
                        inr(product.price),
                        style: mono(
                          size: 12,
                          weight: FontWeight.w600,
                          spacing: 0,
                        ),
                      ),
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
                          Text(
                            inr(product.price),
                            style: mono(
                              size: 15,
                              weight: FontWeight.w600,
                              spacing: 0,
                            ),
                          ),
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
