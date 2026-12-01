import 'package:flutter/foundation.dart';

import 'products.dart';

/// The dresses saved with the heart. A single app-wide instance, see [wishlist].
class WishlistModel extends ChangeNotifier {
  // Insertion order = the order they were saved in.
  final Set<String> _ids = {};

  /// The saved dresses, most recently saved last.
  List<Product> get products => [
    for (final id in _ids) kProducts.firstWhere((p) => p.id == id),
  ];

  int get count => _ids.length;

  bool has(Product p) => _ids.contains(p.id);

  void toggle(Product p) {
    if (!_ids.add(p.id)) _ids.remove(p.id);
    notifyListeners();
  }

  void clear() {
    _ids.clear();
    notifyListeners();
  }
}

final WishlistModel wishlist = WishlistModel();
