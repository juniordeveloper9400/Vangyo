import 'package:flutter/foundation.dart';

import 'products.dart';

class BagLine {
  BagLine(this.product, this.size, this.colour, this.qty);

  final Product product;
  final String size;
  final String colour;
  int qty;
}

/// The shopping bag. A single app-wide instance, see [bag].
class BagModel extends ChangeNotifier {
  final List<BagLine> _lines = [];

  List<BagLine> get lines => List.unmodifiable(_lines);
  int get count => _lines.fold(0, (sum, l) => sum + l.qty);
  int get total => _lines.fold(0, (sum, l) => sum + l.product.price * l.qty);

  bool contains(Product p) => _lines.any((l) => l.product.id == p.id);

  void add(Product p, String size, [String? colour]) {
    final c = colour ?? p.toneLabel;
    final i = _lines.indexWhere(
      (l) => l.product.id == p.id && l.size == size && l.colour == c,
    );
    if (i >= 0) {
      _lines[i].qty++;
    } else {
      _lines.add(BagLine(p, size, c, 1));
    }
    notifyListeners();
  }

  void setQty(BagLine line, int qty) {
    if (qty <= 0) {
      _lines.remove(line);
    } else {
      line.qty = qty;
    }
    notifyListeners();
  }

  void remove(BagLine line) {
    _lines.remove(line);
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }
}

final BagModel bag = BagModel();
