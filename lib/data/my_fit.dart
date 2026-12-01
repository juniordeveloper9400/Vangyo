import 'auth.dart';
import 'fit.dart';
import 'products.dart';

/// How a dress sits on the signed-in shopper: the size to take and how it fits.
/// Null when she has not added her height and weight.
class MyFit {
  const MyFit(this.product, this.size, this.result);

  final Product product;

  /// The size that suits her best.
  final String size;
  final FitResult result;

  /// Comfortable in every place, and not baggy anywhere.
  bool get fits =>
      result.comfortable && result.areas.every((a) => a.level != FitLevel.loose);

  /// Higher is a closer match.
  int get score => result.areas.fold(0, (sum, a) {
    return sum +
        switch (a.level) {
          FitLevel.perfect => 3,
          FitLevel.snug => 2,
          FitLevel.relaxed => 2,
          FitLevel.loose => 1,
          FitLevel.tooTight => 0,
        };
  });
}

/// How [p] fits the signed-in shopper, or null if we do not know her size.
MyFit? myFitFor(Product p) {
  final body = auth.profile.body;
  if (body == null) return null;
  final size = recommendSize(p, body);
  return MyFit(p, size, evaluateFit(p, size, body));
}

/// The dresses that fit her, closest match first. Empty if we do not know her
/// size.
List<Product> dressesThatFit(List<Product> all) {
  final fits = <MyFit>[];
  for (final p in all) {
    final f = myFitFor(p);
    if (f != null && f.fits) fits.add(f);
  }
  // Closest match first; dresses that tie keep their usual order.
  final order = {for (var i = 0; i < all.length; i++) all[i].id: i};
  fits.sort((a, b) {
    final c = b.score.compareTo(a.score);
    return c != 0 ? c : order[a.product.id]!.compareTo(order[b.product.id]!);
  });
  return [for (final f in fits) f.product];
}
