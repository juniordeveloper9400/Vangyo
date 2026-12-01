import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/main.dart';
import 'package:vangyo/widgets/splash.dart';

Future<void> ms(WidgetTester t, int total) async {
  for (var k = 0; k < total ~/ 50; k++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('the opening logo waits until the app has loaded', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final loaded = Completer<void>();
    await tester.pumpWidget(VangyoApp(ready: loaded.future));

    // Well past the normal opening time, but still loading: the logo stays.
    await ms(tester, 6000);
    expect(navLogoVisible.value, isFalse);

    // Loaded: the logo flies up and lands in the corner.
    loaded.complete();
    await ms(tester, 600);
    expect(navLogoVisible.value, isFalse); // still on its way
    await ms(tester, 1500);
    expect(navLogoVisible.value, isTrue);
    expect(find.text('PICK IT\nOFF THE RAIL.'), findsOneWidget);
  });

  testWidgets('a load that fails does not trap the shopper on the logo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      VangyoApp(
        ready: Future<void>.delayed(
          const Duration(milliseconds: 1500),
        ).then((_) => throw StateError('photo missing')),
      ),
    );
    await ms(tester, 4000);
    expect(navLogoVisible.value, isTrue);
  });

  testWidgets('tapping skips the opening even while loading', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final loaded = Completer<void>();
    await tester.pumpWidget(VangyoApp(ready: loaded.future));
    await ms(tester, 1500);
    await tester.tapAt(const Offset(640, 400));
    await ms(tester, 800);
    expect(navLogoVisible.value, isTrue);
    loaded.complete(); // let the waiting code finish
    await ms(tester, 200);
  });
}
