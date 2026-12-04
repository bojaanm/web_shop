import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class CartItem {
  final String id, name, image;
  final double price;
  int qty;
  CartItem(this.id, this.name, this.image, this.price, this.qty);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'image': image, 'price': price, 'qty': qty};
  factory CartItem.fromJson(Map m) =>
      CartItem(m['id'], m['name'], m['image'], (m['price'] as num).toDouble(), m['qty']);
}

/// Korpa se čuva u localStorage-u browsera (shared_preferences) – preživi refresh i zatvaranje.
class Cart extends ChangeNotifier {
  static final i = Cart();
  final items = <String, CartItem>{};
  int get count => items.values.fold(0, (s, e) => s + e.qty);
  double get subtotal => items.values.fold(0, (s, e) => s + e.price * e.qty);
  double get total => items.isEmpty ? 0 : subtotal + shippingFee;

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString('cart');
    if (raw != null) {
      for (final m in jsonDecode(raw)) {
        final c = CartItem.fromJson(m);
        items[c.id] = c;
      }
      notifyListeners();
    }
  }

  void add(Product p, [int qty = 1]) {
    final c = items[p.id];
    final n = (c?.qty ?? 0) + qty;
    items[p.id] = CartItem(p.id, p.name, p.image, p.price, n > p.stock ? p.stock : n);
    _save();
  }

  void setQty(String id, int q) {
    if (q <= 0) { items.remove(id); } else { items[id]?.qty = q; }
    _save();
  }

  void clear() { items.clear(); _save(); }

  Future<void> _save() async {
    notifyListeners();
    (await SharedPreferences.getInstance())
        .setString('cart', jsonEncode(items.values.map((e) => e.toJson()).toList()));
  }
}
