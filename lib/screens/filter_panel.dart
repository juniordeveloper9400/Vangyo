import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/filters.dart';
import '../data/products.dart';
import '../data/shops.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Slides the filter panel in from the right. Resolves to the new filter when
/// the shopper taps "Show dresses", or null if they dismissed it.
Future<DressFilter?> showFilterPanel(
  BuildContext context,
  DressFilter current,
) {
  return showGeneralDialog<DressFilter>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close filters',
    barrierColor: kBlack.withValues(alpha: 0.78),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.centerRight,
      child: FilterPanel(initial: current),
    ),
    transitionBuilder: (context, anim, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

class FilterPanel extends StatefulWidget {
  const FilterPanel({super.key, required this.initial});

  final DressFilter initial;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  late DressFilter _f = widget.initial;

  static Set<T> _toggle<T>(Set<T> set, T v) =>
      set.contains(v) ? ({...set}..remove(v)) : {...set, v};

  @override
  Widget build(BuildContext context) {
    final width = math.min(460.0, MediaQuery.sizeOf(context).width);
    final shown = _f.apply(kProducts).length;

    return Material(
      color: kWhite,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: kBlack)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.filter_alt_outlined,
                      size: 20,
                      color: kBlack,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'FILTER',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.4,
                      ),
                    ),
                    const Spacer(),
                    Hoverable(
                      onTap: () => Navigator.of(context).pop(),
                      semanticLabel: 'Close filters',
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    if (auth.profile.hasBody)
                      _Group(
                        title: 'For you',
                        children: [
                          _Opt(
                            'Dresses that fit me',
                            _f.fitsMe,
                            () => setState(
                              () => _f = _f.copyWith(fitsMe: !_f.fitsMe),
                            ),
                          ),
                        ],
                      ),
                    _Group(
                      title: 'Sort by',
                      children: [
                        for (final s in SortBy.values)
                          _Opt(
                            s.label,
                            _f.sort == s,
                            () => setState(() => _f = _f.copyWith(sort: s)),
                          ),
                      ],
                    ),
                    _Group(
                      title: 'Shop',
                      children: [
                        for (final s in kShops)
                          _Opt(
                            s.name,
                            _f.shops.contains(s.id),
                            () => setState(
                              () => _f = _f.copyWith(
                                shops: _toggle(_f.shops, s.id),
                              ),
                            ),
                          ),
                      ],
                    ),
                    _Group(
                      title: 'Size',
                      children: [
                        for (final s in kSizes)
                          _Opt(
                            s,
                            _f.sizes.contains(s),
                            () => setState(
                              () =>
                                  _f = _f.copyWith(sizes: _toggle(_f.sizes, s)),
                            ),
                            square: true,
                          ),
                      ],
                    ),
                    _Group(
                      title: 'Colour',
                      children: [
                        for (final c in allColours())
                          _Opt(
                            c,
                            _f.colours.contains(c),
                            () => setState(
                              () => _f = _f.copyWith(
                                colours: _toggle(_f.colours, c),
                              ),
                            ),
                          ),
                      ],
                    ),
                    _Group(
                      title: 'Type',
                      children: [
                        for (final t in DressType.values)
                          _Opt(
                            t.label,
                            _f.types.contains(t),
                            () => setState(
                              () =>
                                  _f = _f.copyWith(types: _toggle(_f.types, t)),
                            ),
                          ),
                      ],
                    ),
                    _Group(
                      title: 'Price',
                      children: [
                        for (final b in PriceBand.values)
                          _Opt(
                            b.label,
                            _f.prices.contains(b),
                            () => setState(
                              () => _f = _f.copyWith(
                                prices: _toggle(_f.prices, b),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: kBlack)),
                ),
                child: Row(
                  children: [
                    Hoverable(
                      onTap: _f.isActive
                          ? () => setState(() => _f = DressFilter.none)
                          : null,
                      semanticLabel: 'Clear all filters',
                      builder: (_, active) => Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Text(
                          'CLEAR ALL',
                          style:
                              mono(
                                weight: FontWeight.w600,
                                color: _f.isActive ? kBlack : kHair,
                              ).copyWith(
                                decoration: TextDecoration.underline,
                                decorationThickness: active ? 2 : 1,
                              ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: VButton(
                        label: shown == 0
                            ? 'No dresses match'
                            : 'Show $shown ${shown == 1 ? 'dress' : 'dresses'}',
                        onTap: () => Navigator.of(context).pop(_f),
                      ),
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

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kHair)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: mono(weight: FontWeight.w600)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}

/// One option in a filter group: black when chosen.
class _Opt extends StatelessWidget {
  const _Opt(this.label, this.selected, this.onTap, {this.square = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool square;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: '$label${selected ? ', selected' : ''}',
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: square ? 52 : null,
        height: square ? 52 : null,
        alignment: square ? Alignment.center : null,
        padding: square
            ? null
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kBlack : (active ? kSoft : kWhite),
          border: Border.all(color: kBlack),
        ),
        child: Text(
          square ? label : label.toUpperCase(),
          style: square
              ? mono(
                  size: 14,
                  weight: FontWeight.w700,
                  spacing: 0.02,
                  color: selected ? kWhite : kBlack,
                )
              : TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: selected ? kWhite : kBlack,
                ),
        ),
      ),
    );
  }
}
