import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/widgets/hanging_banner.dart';

void main() {
  testWidgets(
    'dresses hang side-on; tap turns one to the front, tap again picks',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Product? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HangingBanner(onPick: (p, _, _) => picked = p)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Side view at first: no price label is visible on any dress.
      expect(find.text('PICK +'), findsNothing);
      final label = find.text(inr(kProducts.first.price));
      double labelOpacity() => tester
          .widget<Opacity>(
            find
                .ancestor(of: label.first, matching: find.byType(Opacity))
                .first,
          )
          .opacity;
      expect(labelOpacity(), 0);

      // Tap the dress nearest the middle of the screen.
      await tester.tapAt(const Offset(640, 200));
      await tester.pump();
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(picked, isNull);

      // One dress is now facing front, its label fully shown.
      final opaque = find.byWidgetPredicate(
        (w) => w is Opacity && w.opacity == 1,
      );
      expect(opaque, findsWidgets);

      // Tapping it again picks it.
      await tester.tapAt(const Offset(640, 200));
      await tester.pump();
      expect(picked, isNotNull);
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    },
  );
}
