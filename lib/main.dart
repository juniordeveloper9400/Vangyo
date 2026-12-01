import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'screens/about_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/collection_screen.dart';
import 'screens/home_screen.dart';
import 'screens/showcase_screen.dart';
import 'screens/wishlist_screen.dart';
import 'screens/site_page.dart';
import 'theme.dart';
import 'widgets/dress.dart';
import 'widgets/splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy(); // /collection instead of /#/collection
  await DressImages.load();
  // The opening screen stays up until every dress photo is loaded and decoded.
  runApp(VangyoApp(ready: DressRaster.warmAll()));
}

class VangyoApp extends StatelessWidget {
  const VangyoApp({super.key, this.ready});

  /// Completes when everything the app needs is loaded. The opening logo waits
  /// for it before it flies up. Null: nothing to wait for.
  final Future<void>? ready;

  static Route<dynamic> _route(RouteSettings settings) {
    final path = Uri.tryParse(settings.name ?? '/')?.path ?? '/';
    final (name, page) = switch (path) {
      Routes.collection => (Routes.collection, const CollectionScreen()),
      Routes.trending => (Routes.trending, const TrendingScreen()),
      Routes.offers => (Routes.offers, const OffersScreen()),
      Routes.about => (Routes.about, const AboutScreen()),
      Routes.cart => (Routes.cart, const CartScreen()),
      Routes.wishlist => (Routes.wishlist, const WishlistScreen()),
      _ => (Routes.home, const HomeScreen()),
    };
    return PageRouteBuilder<void>(
      settings: RouteSettings(name: name),
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VANGYO',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: Routes.home,
      // Open exactly the page in the address bar, with nothing beneath it.
      onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
      onGenerateRoute: _route,
      builder: (context, child) =>
          SplashGate(ready: ready, child: child ?? const SizedBox()),
    );
  }
}
