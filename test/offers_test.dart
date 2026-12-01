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
  phoneTests();
  setUp(bag.clear);

  test('offers and trending lists are sorted and consistent', () {
    expect(kOffers, isNotEmpty);
    expect(kTrending, isNotEmpty);
    for (final p in kOffers) {
      expect(p.mrp! > p.price, isTrue, reason: p.id);
      expect(p.offerPercent, inInclusiveRange(1, 90));
      expect(p.saving, p.mrp! - p.price);
    }
    final pct = kOffers.map((p) => p.offerPercent).toList();
    expect(pct, [...pct]..sort((a, b) => b.compareTo(a)));
    final ranks = kTrending.map((p) => p.trend!).toList();
    expect(ranks, [...ranks]..sort());
    expect(ranks.toSet().length, ranks.length, reason: 'ranks are unique');
  });

  testWidgets('offers and trending pages open from the navbar', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);

    await tester.tap(find.text('OFFERS').first);
    await settle(tester);
    expect(find.text('OFFERS'), findsWidgets);
    expect(find.textContaining('UP TO'), findsOneWidget);
    expect(find.textContaining('% OFF'), findsWidgets);

    await tester.tap(find.text('TRENDING').first);
    await settle(tester);
    expect(find.textContaining('MOST PICKED THIS WEEK'), findsOneWidget);
    expect(find.text('▲ TRENDING'), findsNothing); // every dress is, so no tag
  });

  testWidgets('home shows the offers and trending sections', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);
    await tester.scrollUntilVisible(
      find.text('ON OFFER\nRIGHT NOW'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ON OFFER\nRIGHT NOW'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TRENDING\nNOW'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('TRENDING\nNOW'), findsOneWidget);
  });
}

void phoneTests() {
  testWidgets('offers and trending fit a phone screen', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await settle(tester, 3000);
    await tester.scrollUntilVisible(
      find.text('TRENDING\nNOW'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(tester.takeException(), isNull);

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pushNamed('/offers');
    await settle(tester);
    expect(tester.takeException(), isNull);
    nav.pushReplacementNamed('/trending');
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
