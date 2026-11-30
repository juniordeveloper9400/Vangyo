import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/main.dart';

Future<void> settle(WidgetTester t, [int ms = 700]) async {
  for (var k = 0; k < ms ~/ 100; k++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(bag.clear);

  testWidgets('navbar opens the collection, about and bag pages', (tester) async {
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

    await tester.tap(find.text('BAG').first);
    await settle(tester);
    expect(find.text('YOUR BAG'), findsOneWidget);
    expect(find.text('NOTHING HERE YET'), findsOneWidget);

    // Back goes to the page we came from (the bag opens on top).
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await settle(tester);
    expect(find.text('ABOUT VANGYO'), findsOneWidget);
  });

  testWidgets('the bag page lists dresses grouped by shop with a total', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    bag.add(kProducts[0], 'M');
    bag.add(kProducts[1], 'S');
    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);

    await tester.tap(find.text('BAG').first);
    await settle(tester);
    expect(find.text('YOUR BAG'), findsOneWidget);
    expect(find.text('2 DRESSES FROM 2 SHOPS'), findsOneWidget);
    expect(find.text('SUMMARY'), findsOneWidget);
    expect(find.text(inr(kProducts[0].price + kProducts[1].price)), findsWidgets);

    await tester.tap(find.text('EMPTY THE BAG'));
    await settle(tester);
    expect(find.text('NOTHING HERE YET'), findsOneWidget);
  });
}
