import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/auth.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/main.dart';
import 'package:vangyo/widgets/dress.dart';
import 'package:vangyo/widgets/product_card.dart';

Future<void> ms(WidgetTester t, int total) async {
  for (var k = 0; k < total ~/ 50; k++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    bag.clear();
    auth.reset();
  });

  testWidgets('add to cart asks you to sign in, shows the fit, then adds', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await DressImages.load();
      await DressRaster.warmAll();
    });

    await tester.pumpWidget(const VangyoApp());
    await ms(tester, 3000);
    await tester.tap(find.text('COLLECTION').first);
    await ms(tester, 800);
    await tester.tap(find.byType(ProductCard).first);
    await ms(tester, 1500);

    // Add to cart -> not signed in -> the sign-in window.
    final add = find.textContaining('ADD TO CART');
    expect(add, findsWidgets);
    await tester.ensureVisible(add.first);
    await tester.tap(add.first);
    await ms(tester, 500);
    expect(find.text('SIGN IN'), findsWidgets);
    expect(bag.count, 0);

    // A wrong password is refused with a message.
    await tester.tap(find.text('NEW HERE? CREATE AN ACCOUNT'));
    await ms(tester, 300);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Asha');
    await tester.enterText(fields.at(1), 'asha@example.com');
    await tester.enterText(fields.at(2), 'abc'); // too short
    await tester.tap(find.text('CREATE ACCOUNT').last);
    await ms(tester, 300);
    expect(find.textContaining('AT LEAST 6'), findsOneWidget);
    expect(auth.signedIn, isFalse);

    await tester.enterText(fields.at(2), 'secret123');
    await tester.tap(find.text('CREATE ACCOUNT').last);
    await ms(tester, 800);
    expect(auth.signedIn, isTrue);

    // Signed in -> the fit check opens (nothing in the cart yet).
    expect(find.text('FIT CHECK'), findsOneWidget);
    expect(bag.count, 0);

    // Height and weight give a fit check.
    final hw = find.byType(TextField);
    await tester.enterText(hw.at(0), '162');
    await tester.enterText(hw.at(1), '56');
    await ms(tester, 600);
    expect(auth.profile.heightCm, 162);
    expect(auth.profile.weightKg, 56);
    expect(find.textContaining('YOU '), findsWidgets);
    expect(find.text('LENGTH'), findsOneWidget);

    // Add from the fit check.
    final go = find.textContaining('ADD TO CART — SIZE');
    await tester.ensureVisible(go);
    await tester.tap(go);
    await ms(tester, 1200);
    expect(bag.count, 1);
    expect(find.text('FIT CHECK'), findsNothing);
  });

  testWidgets('a signed-in shopper goes straight to the fit check', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await DressImages.load();
      await DressRaster.warmAll();
    });
    auth.signUp(name: 'Asha', email: 'a@b.co', password: 'secret1');
    auth.saveProfile(const Profile(heightCm: 170, weightKg: 62, skin: 1));

    await tester.pumpWidget(const VangyoApp());
    await ms(tester, 3000);
    await tester.tap(find.text('COLLECTION').first);
    await ms(tester, 800);
    await tester.tap(find.byType(ProductCard).first);
    await ms(tester, 1500);
    final add = find.textContaining('ADD TO CART');
    await tester.ensureVisible(add.first);
    await tester.tap(add.first);
    await ms(tester, 900);
    expect(find.text('FIT CHECK'), findsOneWidget);
    // Their saved details are already filled in.
    expect(find.text('170'), findsOneWidget);
    expect(find.text('62'), findsOneWidget);
    expect(kProducts, isNotEmpty);
  });
}
