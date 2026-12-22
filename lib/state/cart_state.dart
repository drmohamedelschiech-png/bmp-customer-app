import 'package:flutter/foundation.dart';
import '../models/product.dart';

class CartState extends ChangeNotifier {
  // The client can no longer see exact stock; the order RPC is what
  // rejects anything above what the branch really has.
  static const int maxPerItem = 5;

  final Map<String, int> _items = {};
  final Map<String, Product> _products = {};
  Map<String, int> get items => Map.unmodifiable(_items);
  List<Product> get selectedProducts => _items.keys
      .where(_products.containsKey).map((id) => _products[id]!).toList(growable: false);
  int get count => _items.values.fold(0, (a, b) => a + b);

  double get subtotal => selectedProducts.fold(
      0.0, (sum, product) => sum + product.price * (_items[product.id] ?? 0));

  double total(List<Product> fallback) {
    final lookup = {...{for (final p in fallback) p.id: p}, ..._products};
    return _items.entries.fold(0.0, (sum, e) =>
      sum + (lookup[e.key]?.price ?? 0) * e.value);
  }

  bool add(Product product) {
    final current = _items[product.id] ?? 0;
    if (current >= maxPerItem) return false;
    _products[product.id] = product;
    _items.update(product.id, (q) => q + 1, ifAbsent: () => 1);
    notifyListeners();
    return true;
  }

  void decrement(Product product) {
    final current = _items[product.id] ?? 0;
    if (current <= 1) {
      _items.remove(product.id);
      _products.remove(product.id);
    } else {
      _items[product.id] = current - 1;
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _products.clear();
    notifyListeners();
  }
}
