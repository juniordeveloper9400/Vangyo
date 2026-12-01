import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../data/auth.dart';
import '../data/bag.dart';
import '../data/wishlist.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import '../widgets/splash.dart' show navLogoVisible;
import 'account_screen.dart';

/// The pages of the app.
abstract final class Routes {
  static const home = '/';
  static const collection = '/collection';
  static const trending = '/trending';
  static const offers = '/offers';
  static const about = '/about';
  static const wishlist = '/wishlist';
  static const cart = '/cart';
}

/// Opens one of the pages. The bottom bar (phone) and the top bar (desktop)
/// both work like tabs: going to the home page returns to it, and between the
/// other pages the current page is replaced, so Back never piles up.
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
  if (route == Routes.home) {
    var found = false;
    nav.popUntil((r) {
      if (r.settings.name == Routes.home) {
        found = true;
        return true;
      }
      return r.isFirst;
    });
    if (!found) nav.pushReplacementNamed(Routes.home);
  } else if (current == Routes.home) {
    nav.pushNamed(route);
  } else {
    nav.pushReplacementNamed(route);
  }
}

/// The frame every page shares: a plain top bar with just the logo, the footer at the end,
/// and on a phone the bottom bar (home, collection, wishlist, cart).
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
            _NavBar(route: widget.route, gut: gut, wide: !isApp(context)),
            ...widget.slivers,
            SliverToBoxAdapter(
              child: _Footer(gut: gut, width: width),
            ),
          ],
        ),
        bottomNavigationBar: isApp(context)
            ? _BottomNav(route: widget.route)
            : null,
      ),
    );
  }
}

// ───────── Top bar ─────────

class _NavBar extends StatelessWidget {
  const _NavBar({required this.route, required this.gut, required this.wide});

  final String route;
  final double gut;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: false, // scrolls away: only seen at the top of the page
      floating: false,
      automaticallyImplyLeading: false,
      toolbarHeight: wide ? 64 : 56,
      titleSpacing: gut,
      backgroundColor: kWhite,
      foregroundColor: kBlack,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      actionsPadding: EdgeInsets.only(right: gut),
      title: Row(
        children: [
          Hoverable(
            onTap: () => goTo(context, Routes.home),
            semanticLabel: 'VANGYO home',
            // Hidden while the opening logo flies in; it takes this spot.
            builder: (_, _) => ValueListenableBuilder<bool>(
              valueListenable: navLogoVisible,
              builder: (_, shown, child) => Opacity(
                opacity: shown ? 1 : 0,
                child: child,
              ),
              child: const LogoLockup(showName: false, color: kBlack),
            ),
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
              'Trending',
              route == Routes.trending,
              () => goTo(context, Routes.trending),
            ),
            const SizedBox(width: 32),
            _NavLink(
              'Offers',
              route == Routes.offers,
              () => goTo(context, Routes.offers),
            ),
            const SizedBox(width: 32),
            _NavLink(
              'About',
              route == Routes.about,
              () => goTo(context, Routes.about),
            ),
            const SizedBox(width: 28),
          ],
        ],
      ),
      actions: [
        if (wide) ...[
          _AccountButton(onTap: () => showAccountSheet(context)),
          const SizedBox(width: 12),
          _IconButton(
            icon: Icons.favorite_border,
            activeIcon: Icons.favorite,
            label: 'Wishlist',
            current: route == Routes.wishlist,
            count: wishlist,
            countOf: () => wishlist.count,
            onTap: () => goTo(context, Routes.wishlist),
          ),
          const SizedBox(width: 12),
          _IconButton(
            icon: Icons.shopping_cart_outlined,
            activeIcon: Icons.shopping_cart,
            label: 'Cart',
            current: route == Routes.cart,
            count: bag,
            countOf: () => bag.count,
            onTap: () => goTo(context, Routes.cart),
          ),
        ],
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
              color: current || active ? kBlack : Colors.transparent,
            ),
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: mono(
            color: kBlack,
            weight: current ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// The account button: a person, or the shopper's initial once signed in.
class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: auth.signedIn ? 'My account' : 'Sign in',
      builder: (_, hover) => ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final u = auth.user;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 46,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hover ? kBlack : kWhite,
              border: Border.all(color: kBlack),
            ),
            child: u == null
                ? Icon(
                    Icons.person_outline,
                    size: 22,
                    color: hover ? kWhite : kBlack,
                  )
                : Text(
                    u.name.trim().isEmpty ? '?' : u.name.trim()[0].toUpperCase(),
                    style: display(
                      20,
                      color: hover ? kWhite : kBlack,
                      spacing: 0,
                      height: 1,
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// A square icon button for the top bar (wishlist, cart) with its count.
class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.current,
    required this.count,
    required this.countOf,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool current; // we are on this page
  final Listenable count;
  final int Function() countOf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: 'Open $label',
      builder: (_, hover) {
        final dark = hover || current; // black button, white icon
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46,
          height: 42,
          decoration: BoxDecoration(
            color: dark ? kBlack : kWhite,
            border: Border.all(color: kBlack),
          ),
          child: ListenableBuilder(
            listenable: count,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  current ? activeIcon : icon,
                  size: 22,
                  color: dark ? kWhite : kBlack,
                ),
                Positioned(
                  top: -8,
                  right: -8,
                  child: _Count(countOf(), onDark: dark, show: countOf() > 0),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The little pill with a count; it pops whenever the number changes.
class _Count extends StatelessWidget {
  const _Count(this.count, {required this.onDark, this.show = true});

  final int count;
  final bool onDark;
  final bool show;

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: 1.5, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onDark ? kWhite : kBlack,
          border: Border.all(color: onDark ? kBlack : kWhite),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '$count',
          style: mono(
            size: 10,
            weight: FontWeight.w700,
            spacing: 0,
            color: onDark ? kBlack : kWhite,
          ),
        ),
      ),
    );
  }
}

// ───────── Bottom bar (phone) ─────────

/// The app's tab bar: Home, Collection, Wishlist and Cart.
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: kBlack,
        border: Border(top: BorderSide(color: Color(0x33FFFFFF))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: ListenableBuilder(
            listenable: Listenable.merge([bag, wishlist, auth]),
            builder: (context, _) => Row(
              children: [
                _Tab(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  current: route == Routes.home,
                  onTap: () => goTo(context, Routes.home),
                ),
                _Tab(
                  label: 'Collection',
                  icon: Icons.checkroom_outlined,
                  activeIcon: Icons.checkroom,
                  current: route == Routes.collection,
                  onTap: () => goTo(context, Routes.collection),
                ),
                _Tab(
                  label: 'Wishlist',
                  icon: Icons.favorite_border,
                  activeIcon: Icons.favorite,
                  current: route == Routes.wishlist,
                  count: wishlist.count,
                  onTap: () => goTo(context, Routes.wishlist),
                ),
                _Tab(
                  label: auth.signedIn ? 'Account' : 'Sign in',
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  current: false,
                  onTap: () => showAccountSheet(context),
                ),
                _Tab(
                  label: 'Cart',
                  icon: Icons.shopping_cart_outlined,
                  activeIcon: Icons.shopping_cart,
                  current: route == Routes.cart,
                  count: bag.count,
                  onTap: () => goTo(context, Routes.cart),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.current,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool current;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = current ? kWhite : const Color(0xFF8A8A8A);
    return Expanded(
      child: Semantics(
        button: true,
        selected: current,
        label: count > 0 ? '$label, $count' : label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(current ? activeIcon : icon, size: 24, color: fg),
                  Positioned(
                    top: -6,
                    right: -12,
                    child: _Count(count, onDark: true, show: count > 0),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label.toUpperCase(),
                style: mono(
                  size: 10,
                  weight: current ? FontWeight.w700 : FontWeight.w500,
                  spacing: 0.08,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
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
                ('Trending', Routes.trending),
                ('Offers', Routes.offers),
                ('About', Routes.about),
                ('Wishlist', Routes.wishlist),
                ('Cart', Routes.cart),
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
