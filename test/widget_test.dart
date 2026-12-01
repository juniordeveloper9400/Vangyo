import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/main.dart';

void main() {
  setUp(bag.clear);

  testWidgets('home screen shows the banner and shop', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('VANGYO'), findsWidgets);
    expect(find.text('PICK IT\nOFF THE RAIL.'), findsOneWidget);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsWidgets);
    expect(find.text('BAG'), findsNothing);
  });

  testWidgets('bag keeps lines per size', (tester) async {
    bag.add(kProducts.first, 'M');
    bag.add(kProducts.first, 'M');
    bag.add(kProducts.first, 'L');
    expect(bag.count, 3);
    expect(bag.lines.length, 2);
    expect(bag.total, kProducts.first.price * 3);
  });

  test('prices use Indian grouping', () {
    expect(inr(0), '₹0');
    expect(inr(999), '₹999');
    expect(inr(1299), '₹1,299');
    expect(inr(24990), '₹24,990');
    expect(inr(125000), '₹1,25,000');
    expect(inr(10000000), '₹1,00,00,000');
  });
}
