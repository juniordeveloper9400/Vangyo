import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/data/wishlist.dart';
import 'package:vangyo/main.dart';
import 'package:vangyo/widgets/product_card.dart';

Future<void> settle(WidgetTester t, [int ms = 700]) async {
  for (var k = 0; k < ms ~/ 100; k++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    bag.clear();
    wishlist.clear();
  });

  testWidgets('navbar opens the collection, about, wishlist and cart pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000); // the opening logo, then the page

    // Home
    expect(find.text('PICK IT\nOFF THE RAIL.'), findsOneWidget);

    await tester.tap(find.text('COLLECTION').first);
    await settle(tester);
    expect(find.text('THE COLLECTION'), findsOneWidget);
    expect(find.text('PICK IT\nOFF THE RAIL.'), findsNothing);

    await tester.tap(find.text('ABOUT').first);
    await settle(tester);
    expect(find.text('ABOUT VANGYO'), findsOneWidget);
    expect(find.text('THE COLLECTION'), findsNothing);

    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await settle(tester);
    expect(find.text('YOUR CART'), findsOneWidget);
    expect(find.text('NOTHING HERE YET'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await settle(tester);
    expect(find.text('WISHLIST'), findsWidgets);
    expect(find.text('YOUR CART'), findsNothing);
  });

  testWidgets('the cart page lists dresses grouped by shop with a total', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    bag.add(kProducts[0], 'M');
    bag.add(kProducts[1], 'S');
    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);

    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await settle(tester);
    expect(find.text('YOUR CART'), findsOneWidget);
    expect(find.text('2 DRESSES FROM 2 SHOPS'), findsOneWidget);
    expect(find.text('SUMMARY'), findsOneWidget);
    expect(
      find.text(inr(kProducts[0].price + kProducts[1].price)),
      findsWidgets,
    );

    await tester.tap(find.text('EMPTY THE CART'));
    await settle(tester);
    expect(find.text('NOTHING HERE YET'), findsOneWidget);
  });

  testWidgets('phone: favorites in the bottom bar, cart at the top right', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);

    // The four tabs are there and there is no hamburger menu.
    for (final t in ['HOME', 'COLLECTION', 'FAVORITES', 'SIGN IN']) {
      expect(find.text(t), findsOneWidget);
    }
    expect(find.byIcon(Icons.menu), findsNothing);
    // The cart is the icon at the top right, not a tab; no heart up there.
    expect(find.text('CART'), findsNothing);
    expect(find.bySemanticsLabel('Open Cart'), findsOneWidget);
    expect(find.bySemanticsLabel('Open Wishlist'), findsNothing);

    await tester.tap(find.text('COLLECTION'));
    await settle(tester);
    expect(find.text('THE COLLECTION'), findsOneWidget);

    // Save a dress with its heart, then find it on the wishlist tab.
    await tester.tap(find.byType(HeartButton).first);
    await settle(tester, 300);
    await tester.tap(find.text('FAVORITES'));
    await settle(tester);
    expect(find.text('1 DRESS SAVED'), findsOneWidget);
  });
}
