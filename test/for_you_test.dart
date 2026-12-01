import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/auth.dart';
import 'package:vangyo/data/bag.dart';
import 'package:vangyo/data/filters.dart';
import 'package:vangyo/data/my_fit.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/main.dart';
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

  test('without her height and weight nothing is matched', () {
    expect(myFitFor(kProducts.first), isNull);
    expect(dressesThatFit(kProducts), isEmpty);
  });

  test('with them, the dresses that fit her come first, best match first', () {
    auth.signUp(name: 'Asha', email: 'a@b.co', password: 'secret1');
    auth.saveProfile(const Profile(heightCm: 162, weightKg: 56));
    final fits = dressesThatFit(kProducts);
    expect(fits, isNotEmpty);
    for (final p in fits) {
      final f = myFitFor(p)!;
      expect(f.fits, isTrue);
      expect(p.sizes, contains(f.size));
    }
    final scores = [for (final p in fits) myFitFor(p)!.score];
    expect(scores, [...scores]..sort((a, b) => b.compareTo(a)));
  });

  test('the "fits me" filter keeps only those dresses', () {
    auth.signUp(name: 'Asha', email: 'a@b.co', password: 'secret1');
    auth.saveProfile(const Profile(heightCm: 162, weightKg: 56));
    const f = DressFilter(fitsMe: true);
    expect(f.activeCount, 1);
    final out = f.apply(kProducts);
    expect(out.map((p) => p.id).toSet(), dressesThatFit(kProducts).map((p) => p.id).toSet());
    // A heavier, shorter body gets different dresses.
    auth.saveProfile(const Profile(heightCm: 150, weightKg: 95));
    final other = f.apply(kProducts).map((p) => p.id).toSet();
    expect(other == out.map((p) => p.id).toSet(), isFalse);
  });

  testWidgets('creating an account asks for height and weight, and can be skipped', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await ms(tester, 3000);

    // The home page offers to find dresses that fit.
    await tester.tap(find.byIcon(Icons.person_outline).first);
    await ms(tester, 400);
    await tester.tap(find.text('NEW HERE? CREATE AN ACCOUNT'));
    await ms(tester, 300);
    final f = find.byType(TextField);
    await tester.enterText(f.at(0), 'Asha');
    await tester.enterText(f.at(1), 'asha@example.com');
    await tester.enterText(f.at(2), 'secret123');
    await tester.tap(find.text('CREATE ACCOUNT').last);
    await ms(tester, 800);
    expect(auth.signedIn, isTrue);

    // Then, only height and weight, with a way to skip.
    expect(find.text('WHAT FITS YOU?'), findsOneWidget);
    expect(find.text('SKIP FOR NOW'), findsOneWidget);
    await tester.tap(find.text('SKIP FOR NOW'));
    await ms(tester, 500);
    expect(find.text('WHAT FITS YOU?'), findsNothing);
    expect(auth.profile.skipped, isTrue);
    expect(auth.profile.hasBody, isFalse);

    // She is not asked again the next time she signs in.
    auth.signOut();
    expect(auth.signIn(email: 'asha@example.com', password: 'secret123'), isNull);
    expect(auth.profile.shouldAsk, isFalse);
  });

  testWidgets('adding height and weight shows what fits in the collection and cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    auth.signUp(name: 'Asha', email: 'a@b.co', password: 'secret1');
    auth.saveProfile(const Profile(skipped: true));
    await tester.pumpWidget(const VangyoApp());
    await ms(tester, 3000);

    // Home: a nudge, not a wall.
    await tester.scrollUntilVisible(
      find.text('FIND DRESSES THAT FIT YOU'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('FIND DRESSES THAT FIT YOU'), findsOneWidget);
    await tester.tap(find.text('ADD HEIGHT & WEIGHT').first);
    await ms(tester, 400);
    final f = find.byType(TextField);
    await tester.enterText(f.at(0), '162');
    await tester.enterText(f.at(1), '56');
    await tester.tap(find.text('SAVE'));
    await ms(tester, 500);
    expect(auth.profile.hasBody, isTrue);
    expect(find.text('FIND DRESSES THAT FIT YOU'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('FITS\nYOU'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('FITS\nYOU'), findsOneWidget);

    // Collection: the "fits me" button narrows it down.
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed('/collection');
    await ms(tester, 900);
    final total = kProducts.length;
    final fitCount = dressesThatFit(kProducts).length;
    expect(find.textContaining('FITS ME · $fitCount'), findsOneWidget);
    expect(find.textContaining('$total DRESSES'), findsOneWidget);
    await tester.tap(find.textContaining('FITS ME · '));
    await ms(tester, 600);
    expect(find.textContaining('$fitCount ${fitCount == 1 ? 'DRESS' : 'DRESSES'} ·'), findsOneWidget);
    expect(find.byType(ProductCard), findsWidgets);
  });
}
