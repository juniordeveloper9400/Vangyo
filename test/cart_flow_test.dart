import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/auth.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/main.dart';
import 'package:vangyo/widgets/dress.dart';
import 'package:vangyo/widgets/product_card.dart';

Future<void> ms(WidgetTester t, int total) async {
  for (var k = 0; k < total ~/ 50; k++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> openFirstDress(WidgetTester tester) async {
  await tester.pumpWidget(const VangyoApp());
  await ms(tester, 3000);
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushNamed('/collection');
  await ms(tester, 900);
  await tester.tap(find.byType(ProductCard).first);
  await ms(tester, 1500);
}

void main() {
  setUp(() {
    bag.clear();
    auth.reset();
  });

  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

  testWidgets('add to cart asks her to sign in, then for her size (skippable)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await DressImages.load();
      await DressRaster.warmAll();
    });
    await openFirstDress(tester);

    // The dress window says it can tell her size, once she signs in.
    expect(find.text('WILL IT FIT YOU?'), findsOneWidget);

    final add = find.textContaining('ADD TO CART');
    await tester.ensureVisible(add.first);
    await tester.tap(add.first);
    await ms(tester, 500);
    expect(find.text('SIGN IN'), findsWidgets);
    expect(bag.count, 0);

    // A short password is refused with a message.
    await tester.tap(find.text('NEW HERE? CREATE AN ACCOUNT'));
    await ms(tester, 300);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Asha');
    await tester.enterText(fields.at(1), 'asha@example.com');
    await tester.enterText(fields.at(2), 'abc');
    await tester.tap(find.text('CREATE ACCOUNT').last);
    await ms(tester, 300);
    expect(find.textContaining('AT LEAST 6'), findsOneWidget);
    expect(auth.signedIn, isFalse);

    await tester.enterText(fields.at(2), 'secret123');
    await tester.tap(find.text('CREATE ACCOUNT').last);
    await ms(tester, 800);
    expect(auth.signedIn, isTrue);

    // Only height and weight are asked, and she can skip.
    expect(find.text('WHAT FITS YOU?'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.tap(find.text('SKIP FOR NOW'));
    await ms(tester, 800);

    // Signed in, so the dress went into the cart.
    expect(bag.count, 1);
    expect(find.text('WHAT FITS YOU?'), findsNothing);
  });

  testWidgets('with her height and weight the dress window shows her fit', (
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
    auth.saveProfile(const Profile(heightCm: 162, weightKg: 56));

    await openFirstDress(tester);
    expect(find.text('YOUR FIT'), findsOneWidget);
    expect(find.text('BUST'), findsOneWidget);
    expect(find.text('WAIST'), findsOneWidget);
    expect(find.text('HIP'), findsOneWidget);
    expect(find.text('LENGTH'), findsOneWidget);
    expect(find.textContaining('SIZE'), findsWidgets);

    // Signed in with her size known: straight into the cart, no questions.
    final add = find.textContaining('ADD TO CART');
    await tester.ensureVisible(add.first);
    await tester.tap(add.first);
    await ms(tester, 1000);
    expect(bag.count, 1);
  });
}
