import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/main.dart';
import 'package:vangyo/screens/product_sheet.dart';
import 'package:vangyo/widgets/dress.dart';
import 'package:vangyo/widgets/hanging_banner.dart';

Future<void> ms(WidgetTester t, int total) async {
  for (var k = 0; k < total ~/ 50; k++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('a banner dress zooms in from where it hangs', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VangyoApp());
    await ms(tester, 3000);

    final r = tester.getRect(find.byType(HangingBanner));
    final p = Offset(r.center.dx, r.top + r.height * 0.4);
    await tester.tapAt(p); // turn it to the front
    await ms(tester, 1500);
    await tester.tapAt(p); // zoom in
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final origin = tester.widget<DressViewer>(find.byType(DressViewer)).origin!;

    // At the first frame the dress in the window sits on the dress in the
    // banner - it does not start off-screen, below or to the side.
    final nearest = find
        .descendant(
          of: find.byType(DressViewer),
          matching: find.byType(SwayingDress),
        )
        .evaluate()
        .map((e) => tester.getCenter(find.byElementPredicate((x) => x == e)))
        .map((c) => (c - origin).distance)
        .reduce((a, b) => a < b ? a : b);
    expect(nearest, lessThan(60));

    // And it ends in place, with the details beside it.
    await ms(tester, 1500);
    expect(find.byType(DressViewer), findsOneWidget);
  });
}
