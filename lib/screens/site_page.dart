import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../data/bag.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

/// The pages of the app.
abstract final class Routes {
  static const home = '/';
  static const collection = '/collection';
  static const about = '/about';
  static const bag = '/bag';
}

/// Opens one of the pages. From the home page it opens on top (so Back returns
/// to the home page); between the other pages it replaces the current page.
void goTo(BuildContext context, String route) {
  final current = ModalRoute.of(context)?.settings.name ?? Routes.home;
  if (current == route) {
    PrimaryScrollController.maybeOf(context)?.animateTo(
      0,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
    );
    return;
  }
  final nav = Navigator.of(context);
  if (route == Routes.bag || current == Routes.home) {
    nav.pushNamed(route);
  } else {
    nav.pushReplacementNamed(route);
  }
}

/// The frame every page shares: the black navbar on top, the footer at the end.
class SitePage extends StatefulWidget {
  const SitePage({
    super.key,
    required this.route,
    required this.slivers,
    this.controller,
  });

  final String route;
  final List<Widget> slivers;

  /// Pass one to read or drive the scroll position; otherwise the page makes its own.
  final ScrollController? controller;

  @override
  State<SitePage> createState() => _SitePageState();
}

class _SitePageState extends State<SitePage> {
  ScrollController? _own;
  ScrollController get _ctrl =>
      widget.controller ?? (_own ??= ScrollController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gut = gutterOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return PrimaryScrollController(
      controller: _ctrl,
      child: Scaffold(
        body: CustomScrollView(
          controller: _ctrl,
          primary: false,
          slivers: [
            _NavBar(route: widget.route, gut: gut, width: width),
            ...widget.slivers,
            SliverToBoxAdapter(
              child: _Footer(gut: gut, width: width),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────── Navbar ─────────

class _NavBar extends StatelessWidget {
  const _NavBar({required this.route, required this.gut, required this.width});

  final String route;
  final double gut;
  final double width;

  @override
  Widget build(BuildContext context) {
    final wide = width >= 640;
    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      toolbarHeight: 64,
      titleSpacing: gut,
      backgroundColor: kBlack,
      foregroundColor: kWhite,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: const Border(bottom: BorderSide(color: kBlack)),
      actionsPadding: EdgeInsets.only(right: gut),
      title: Row(
        children: [
          Hoverable(
            onTap: () => goTo(context, Routes.home),
            semanticLabel: 'VANGYO home',
            builder: (_, _) => const LogoLockup(),
          ),
          const Spacer(),
          if (wide) ...[
            _NavLink(
              'Collection',
              route == Routes.collection,
              () => goTo(context, Routes.collection),
            ),
            const SizedBox(width: 32),
            _NavLink(
              'About',
              route == Routes.about,
              () => goTo(context, Routes.about),
            ),
            const SizedBox(width: 32),
          ],
        ],
      ),
      actions: [
        if (!wide) ...[_MenuButton(route: route), const SizedBox(width: 10)],
        _BagButton(
          active: route == Routes.bag,
          onTap: () => goTo(context, Routes.bag),
        ),
      ],
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink(this.label, this.current, this.onTap);

  final String label;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: current ? '$label, current page' : label,
      builder: (_, active) => Container(
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: current || active ? kWhite : Colors.transparent,
            ),
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: mono(
            color: kWhite,
            weight: current ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _BagButton extends StatelessWidget {
  const _BagButton({required this.active, required this.onTap});

  final bool active; // we are on the bag page
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: 'Open bag',
      builder: (_, hover) {
        final light = hover || active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: light ? kWhite : kBlack,
            border: Border.all(color: kWhite),
          ),
          child: ListenableBuilder(
            listenable: bag,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'BAG',
                  style: mono(
                    weight: FontWeight.w600,
                    color: light ? kBlack : kWhite,
                  ),
                ),
                const SizedBox(width: 10),
                _Count(bag.count, onDark: !light),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The little pill with the bag count; it pops whenever the number changes.
class _Count extends StatelessWidget {
  const _Count(this.count, {required this.onDark});

  final int count;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: 1.5, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        constraints: const BoxConstraints(minWidth: 22),
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onDark ? kWhite : kBlack,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '$count',
          style: mono(
            size: 11,
            weight: FontWeight.w700,
            spacing: 0,
            color: onDark ? kBlack : kWhite,
          ),
        ),
      ),
    );
  }
}

/// The navigation on narrow screens: a menu button that opens the page list.
class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: kBlack,
        barrierColor: kBlack.withValues(alpha: 0.6),
        shape: const RoundedRectangleBorder(),
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, to) in const [
                  ('Home', Routes.home),
                  ('Collection', Routes.collection),
                  ('About', Routes.about),
                  ('Bag', Routes.bag),
                ])
                  Hoverable(
                    onTap: () {
                      Navigator.of(sheet).pop();
                      goTo(context, to);
                    },
                    semanticLabel: label,
                    builder: (_, active) => Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Color(0x33FFFFFF)),
                        ),
                      ),
                      child: Text(
                        label.toUpperCase(),
                        style: display(
                          34,
                          color: route == to || active
                              ? kWhite
                              : const Color(0xFF8A8A8A),
                          spacing: -0.03,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      semanticLabel: 'Menu',
      builder: (_, active) => Container(
        width: 42,
        height: 40,
        decoration: BoxDecoration(
          color: active ? kWhite : kBlack,
          border: Border.all(color: kWhite),
        ),
        child: Icon(Icons.menu, size: 20, color: active ? kBlack : kWhite),
      ),
    );
  }
}

// ───────── Footer ─────────

class _Footer extends StatelessWidget {
  const _Footer({required this.gut, required this.width});

  final double gut;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(gut, 28, gut, 24),
      decoration: const BoxDecoration(
        color: kWhite,
        border: Border(top: BorderSide(color: kBlack)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 28,
            runSpacing: 10,
            children: [
              for (final (label, to) in const [
                ('Collection', Routes.collection),
                ('About', Routes.about),
                ('Bag', Routes.bag),
              ])
                Hoverable(
                  onTap: () => goTo(context, to),
                  semanticLabel: label,
                  builder: (_, active) => Text(
                    label.toUpperCase(),
                    style: mono(weight: FontWeight.w600).copyWith(
                      decoration: TextDecoration.underline,
                      decorationThickness: active ? 2 : 1,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'VANGYO',
              style: display(
                (width * 0.21).clamp(64.0, 320.0),
                spacing: -0.05,
                height: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '© 2026 VANGYO · PERINTHALMANNA, KERALA',
            style: mono(color: kMute, spacing: 0.1),
          ),
        ],
      ),
    );
  }
}
