import 'package:flutter/material.dart';

import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'site_page.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return SitePage(
      route: Routes.about,
      slivers: [SliverToBoxAdapter(child: _about(context, gut, width))],
    );
  }

  Widget _about(BuildContext context, double gut, double width) {
    final size = (width * 0.072).clamp(30.0, 110.0);
    final dresses = kProducts.length;
    final stocked = kShops
        .where((sh) => kProducts.any((p) => p.shop.id == sh.id))
        .length;

    const steps = [
      (
        '01',
        'PICK',
        'Scroll the rail, turn a dress to the front and zoom in. See its fabric, fit, price and the shop that sells it.',
      ),
      (
        '02',
        'CALL',
        'Tap "Call to hold" on any dress. The shop keeps it aside for you - tell them the style number and your size.',
      ),
      (
        '03',
        'VISIT',
        'Walk in, try it on and pay at the shop. If it is not the one, you have lost nothing.',
      ),
    ];
    final stats = [
      ('${kShops.length}', 'SHOPS'),
      ('$dresses', 'DRESSES ON THE RAIL'),
      ('1', 'TOWN - PERINTHALMANNA'),
    ];
    const grey = Color(0xFFC4C4C4);

    return Container(
      color: kBlack,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        gut,
        (width * 0.09).clamp(56.0, 120.0),
        gut,
        (width * 0.06).clamp(32.0, 80.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Reveal(
            child: Text('ABOUT VANGYO', style: mono(color: kWhite)),
          ),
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
                style: display(
                  size,
                  color: kWhite,
                  spacing: -0.045,
                  height: 0.9,
                ),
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
                      Text(
                        st.$1,
                        style: display(
                          56,
                          color: kWhite,
                          spacing: -0.03,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        st.$2,
                        style: mono(size: 11, color: grey, spacing: 0.1),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: (width * 0.06).clamp(40.0, 80.0)),
          Reveal(
            child: Text(
              'HOW TO HOLD A DRESS',
              style: mono(color: kWhite, weight: FontWeight.w700),
            ),
          ),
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
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: kWhite)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$1, style: mono(size: 11, color: grey)),
                        const SizedBox(height: 8),
                        Text(
                          steps[i].$2,
                          style: display(
                            28,
                            color: kWhite,
                            spacing: -0.02,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          steps[i].$3,
                          style: const TextStyle(color: grey, height: 1.45),
                        ),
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
                OnDarkButton('Pick a dress', () => goTo(context, Routes.home)),
                OnDarkButton(
                  'See the collection',
                  () => goTo(context, Routes.collection),
                  outline: true,
                ),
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
}
