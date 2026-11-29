import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/bag.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/call.dart';
import '../widgets/common.dart';
import '../widgets/dress.dart';

class BagDrawer extends StatelessWidget {
  const BagDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final width = math.min(440.0, MediaQuery.sizeOf(context).width);
    return Drawer(
      width: width,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: bag,
          builder: (context, _) => Column(
            children: [
              Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBlack))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('YOUR BAG', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2.4)),
                    Hoverable(
                      onTap: () => Navigator.of(context).pop(),
                      semanticLabel: 'Close bag',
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
              ),
              Expanded(
                child: bag.lines.isEmpty
                    ? _Empty(onClose: () => Navigator.of(context).pop())
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        children: _groups(context),
                      ),
              ),
              if (bag.lines.isNotEmpty)
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: kBlack))),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.8)),
                          Text(inr(bag.total), style: mono(size: 22, weight: FontWeight.w600, spacing: 0.02)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('PRICES INCLUDE ALL TAXES', style: mono(size: 11, color: kMute, spacing: 0.1)),
                      const SizedBox(height: 16),
                      Text(
                        'NOTHING IS CHARGED HERE. CALL EACH SHOP TO HOLD YOUR DRESSES, THEN PAY AT THE SHOP.',
                        style: mono(size: 11, spacing: 0.08),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bag, one block per shop: its dresses, and a button to call it and hold them.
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
          decoration: BoxDecoration(border: Border.all(color: kBlack), color: kSoft),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('FROM ${shop.name}'.toUpperCase(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 4),
              Text('${shop.phone} · $kShopHours'.toUpperCase(), style: mono(size: 11, color: kMute, spacing: 0.06)),
              const SizedBox(height: 10),
              Text(
                'TELL THEM: ${[
                  for (final l in bag.lines.where((l) => l.product.shop.id == shop.id)) '${l.product.styleNo} ${l.product.name} (${l.size})${l.qty > 1 ? ' x${l.qty}' : ''}',
                ].join(', ')}'
                    .toUpperCase(),
                style: mono(size: 11, spacing: 0.06),
              ),
              const SizedBox(height: 12),
              VButton(label: 'Call to hold', onTap: () => callShop(context, shop)),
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
  const _Empty({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('NOTHING\nON THE\nHANGER.', style: display(40)),
          const SizedBox(height: 14),
          const Text('Pick something off the rail.', style: TextStyle(color: kMute)),
          const SizedBox(height: 24),
          VButton(label: 'Back to the rail', onTap: onClose, expand: false),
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
                Text(p.name.toUpperCase(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${p.toneLabel} · size ${line.size}'.toUpperCase(), style: mono(size: 11, color: kMute, spacing: 0.1)),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(border: Border.all(color: kBlack)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Step('−', () => bag.setQty(line, line.qty - 1), 'Decrease quantity'),
                      SizedBox(
                        width: 28,
                        child: Text('${line.qty}', textAlign: TextAlign.center, style: mono(size: 13, weight: FontWeight.w600, spacing: 0)),
                      ),
                      _Step('+', () => bag.setQty(line, line.qty + 1), 'Increase quantity'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(inr(p.price * line.qty), style: mono(size: 14, weight: FontWeight.w600, spacing: 0)),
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
        child: Text(label, style: mono(size: 16, weight: FontWeight.w600, spacing: 0).copyWith(color: active ? kWhite : kBlack)),
      ),
    );
  }
}
