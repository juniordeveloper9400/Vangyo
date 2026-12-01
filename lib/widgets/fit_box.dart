import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/fit.dart';
import '../data/my_fit.dart';
import '../data/products.dart';
import '../screens/account_screen.dart';
import '../theme.dart';
import 'common.dart';
import 'product_card.dart' show Tag;

/// "Your fit" in the dress window: the size to take, and how the chosen size
/// sits on her bust, waist and hips, and where the hem falls. Asks her to sign
/// in, or to add her height and weight, when we cannot tell yet.
class FitBox extends StatelessWidget {
  const FitBox({
    super.key,
    required this.product,
    required this.size,
    required this.onUseSize,
  });

  final Product product;

  /// The size she has chosen.
  final String size;
  final ValueChanged<String> onUseSize;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final body = auth.profile.body;
        final best = myFitFor(product);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kSoft,
            border: Border.all(color: kBlack),
          ),
          child: body == null || best == null
              ? _ask(context)
              : _result(context, body, best),
        );
      },
    );
  }

  Widget _ask(BuildContext context) {
    final signedIn = auth.signedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('WILL IT FIT YOU?', style: mono(weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          signedIn
              ? 'Add your height and weight and we will tell you the size to take and how it will fit.'
              : 'Sign in and add your height and weight, and we will tell you the size to take and how it will fit.',
          style: const TextStyle(color: kMute, fontSize: 14, height: 1.45),
        ),
        const SizedBox(height: 14),
        VButton(
          label: signedIn ? 'Add height & weight' : 'Sign in',
          inverted: true,
          expand: false,
          onTap: () => signedIn
              ? showMeasureDialog(context, canSkip: false)
              : showAuthDialog(context),
        ),
      ],
    );
  }

  Widget _result(BuildContext context, BodyEstimate body, MyFit best) {
    final fit = evaluateFit(product, size, body);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('YOUR FIT', style: mono(weight: FontWeight.w700)),
            Text(
              '${body.height.round()} CM · ${body.weight.round()} KG',
              style: mono(size: 10, color: kMute, spacing: 0.06),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          fit.headline,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            height: 1.3,
          ),
        ),
        if (best.size != size) ...[
          const SizedBox(height: 10),
          Hoverable(
            onTap: () => onUseSize(best.size),
            semanticLabel: 'Use size ${best.size}',
            builder: (_, active) => Text(
              'BEST FOR YOU: SIZE ${best.size} — USE IT',
              style: mono(weight: FontWeight.w700).copyWith(
                decoration: TextDecoration.underline,
                decorationThickness: active ? 2 : 1,
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 8),
          Text(
            'THIS IS THE BEST SIZE FOR YOU.',
            style: mono(size: 10, color: kMute, spacing: 0.06),
          ),
        ],
        const SizedBox(height: 12),
        for (final a in fit.areas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(a.area, style: mono(weight: FontWeight.w700)),
                ),
                Expanded(
                  child: Text(
                    'YOU ${a.bodyCm.round()} · DRESS ${a.garmentCm.round()} CM',
                    style: mono(size: 10, color: kMute, spacing: 0.04),
                  ),
                ),
                Tag(
                  a.level.label,
                  outline: a.level != FitLevel.tooTight &&
                      a.level != FitLevel.loose,
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: Text('LENGTH', style: mono(weight: FontWeight.w700)),
              ),
              Expanded(
                child: Text(
                  'THE HEM ${fit.hem.description}.'.toUpperCase(),
                  style: mono(size: 10, color: kMute, spacing: 0.04),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'ESTIMATED FROM YOUR HEIGHT AND WEIGHT. TRY IT ON IN THE SHOP — THEY WILL HOLD IT FOR YOU.',
          style: mono(size: 9, color: kMute, spacing: 0.06),
        ),
      ],
    );
  }
}
