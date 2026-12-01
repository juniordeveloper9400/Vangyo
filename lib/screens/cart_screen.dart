import 'package:flutter/material.dart';

import '../data/bag.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/call.dart';
import '../widgets/common.dart';
import '../widgets/dress.dart';
import 'site_page.dart';

/// The cart, as a page: the dresses grouped by shop on the left, a summary on the right.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SitePage(
      route: Routes.cart,
      slivers: [SliverToBoxAdapter(child: _CartBody())],
    );
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody();

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final pad = ((width - 1100) / 2).clamp(gut, double.infinity);

    return ListenableBuilder(
      listenable: bag,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(
          pad,
          (width * 0.06).clamp(36.0, 80.0),
          pad,
          72,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'YOUR CART',
                style: display(
                  (width * 0.07).clamp(40.0, 88.0),
                  spacing: -0.04,
                  height: 0.9,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              bag.lines.isEmpty
                  ? 'NOTHING HERE YET'
                  : '${bag.count} ${bag.count == 1 ? 'DRESS' : 'DRESSES'} FROM ${_shopsIn().length} ${_shopsIn().length == 1 ? 'SHOP' : 'SHOPS'}',
              style: mono(color: kMute),
            ),
            const SizedBox(height: 32),
            if (bag.lines.isEmpty)
              const _Empty()
            else
              LayoutBuilder(
                builder: (context, c) {
                  final list = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _groups(context),
                  );
                  final summary = const _Summary();
                  if (c.maxWidth >= 820) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: list),
                        const SizedBox(width: 48),
                        SizedBox(width: 320, child: summary),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [list, const SizedBox(height: 28), summary],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

List<Shop> _shopsIn() {
  final shops = <Shop>[];
  for (final l in bag.lines) {
    if (!shops.any((s) => s.id == l.product.shop.id)) shops.add(l.product.shop);
  }
  return shops;
}

/// Total and what to do next.
class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(border: Border.all(color: kBlack)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('SUMMARY', style: mono(weight: FontWeight.w700)),
          const SizedBox(height: 16),
          _row('Dresses', '${bag.count}'),
          const SizedBox(height: 8),
          _row('Shops', '${_shopsIn().length}'),
          const SizedBox(height: 14),
          Container(height: 1, color: kBlack),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'TOTAL',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                inr(bag.total),
                style: mono(size: 22, weight: FontWeight.w600, spacing: 0.02),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'PRICES INCLUDE ALL TAXES',
            style: mono(size: 11, color: kMute, spacing: 0.1),
          ),
          const SizedBox(height: 18),
          Text(
            'NOTHING IS CHARGED HERE. CALL EACH SHOP TO HOLD YOUR DRESSES, THEN PAY AT THE SHOP.',
            style: mono(size: 11, spacing: 0.08),
          ),
          const SizedBox(height: 20),
          VButton(
            label: 'Keep browsing',
            inverted: true,
            onTap: () => goTo(context, Routes.collection),
          ),
          const SizedBox(height: 12),
          Center(
            child: Hoverable(
              onTap: bag.clear,
              semanticLabel: 'Empty the cart',
              builder: (_, active) => Text(
                'EMPTY THE CART',
                style: mono(size: 11, weight: FontWeight.w600).copyWith(
                  decoration: TextDecoration.underline,
                  decorationThickness: active ? 2 : 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _row(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label.toUpperCase(), style: mono(size: 12, color: kMute)),
      Text(value, style: mono(size: 13, weight: FontWeight.w600, spacing: 0)),
    ],
  );
}

/// The cart, one block per shop: its dresses, and a button to call it and hold them.
List<Widget> _groups(BuildContext context) {
  final shops = <Shop>[];
  for (final l in bag.lines) {
    if (!shops.any((s) => s.id == l.product.shop.id)) shops.add(l.product.shop);
  }
  return [
    for (final shop in shops) ...[
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: kBlack),
            color: kSoft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FROM ${shop.name}'.toUpperCase(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${shop.phone} · $kShopHours'.toUpperCase(),
                style: mono(size: 11, color: kMute, spacing: 0.06),
              ),
              const SizedBox(height: 10),
              Text(
                'TELL THEM: ${[for (final l in bag.lines.where((l) => l.product.shop.id == shop.id)) '${l.product.styleNo} ${l.product.name} (${l.colour}, ${l.size})${l.qty > 1 ? ' x${l.qty}' : ''}'].join(', ')}'
                    .toUpperCase(),
                style: mono(size: 11, spacing: 0.06),
              ),
              const SizedBox(height: 12),
              VButton(
                label: 'Call to hold',
                onTap: () => callShop(context, shop),
              ),
            ],
          ),
        ),
      ),
      for (final l in bag.lines.where((l) => l.product.shop.id == shop.id)) ...[
        _Line(line: l),
        Container(height: 1, color: kHair),
      ],
    ],
  ];
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('NOTHING\nON THE\nHANGER.', style: display(40)),
          const SizedBox(height: 14),
          const Text(
            'Pick something off the rail.',
            style: TextStyle(color: kMute),
          ),
          const SizedBox(height: 24),
          VButton(
            label: 'Browse the collection',
            onTap: () => goTo(context, Routes.collection),
            expand: false,
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line});

  final BagLine line;

  @override
  Widget build(BuildContext context) {
    final p = line.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            color: kSoft,
            padding: const EdgeInsets.all(10),
            child: Center(child: DressView(p, hanger: false)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${line.colour} · size ${line.size}'.toUpperCase(),
                  style: mono(size: 11, color: kMute, spacing: 0.1),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(border: Border.all(color: kBlack)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Step(
                        '−',
                        () => bag.setQty(line, line.qty - 1),
                        'Decrease quantity',
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${line.qty}',
                          textAlign: TextAlign.center,
                          style: mono(
                            size: 13,
                            weight: FontWeight.w600,
                            spacing: 0,
                          ),
                        ),
                      ),
                      _Step(
                        '+',
                        () => bag.setQty(line, line.qty + 1),
                        'Increase quantity',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                inr(p.price * line.qty),
                style: mono(size: 14, weight: FontWeight.w600, spacing: 0),
              ),
              const SizedBox(height: 10),
              Hoverable(
                onTap: () => bag.remove(line),
                semanticLabel: 'Remove ${p.name}',
                builder: (_, active) => Text(
                  'REMOVE',
                  style: mono(size: 11, spacing: 0.1).copyWith(
                    decoration: TextDecoration.underline,
                    decorationThickness: active ? 2 : 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.label, this.onTap, this.semantic);

  final String label;
  final VoidCallback onTap;
  final String semantic;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: semantic,
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 30,
        height: 30,
        alignment: Alignment.center,
        color: active ? kBlack : kWhite,
        child: Text(
          label,
          style: mono(
            size: 16,
            weight: FontWeight.w600,
            spacing: 0,
          ).copyWith(color: active ? kWhite : kBlack),
        ),
      ),
    );
  }
}
