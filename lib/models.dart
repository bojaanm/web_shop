import 'package:cloud_firestore/cloud_firestore.dart';

const shippingFee = 12.0;
const categories = ['Majice', 'Hlače', 'Trenerke', 'Duksevi', 'Čarape'];
String km(num v) => '${v.toStringAsFixed(2)} KM';

class Product {
  final String id, name, desc, category, image;
  final double price;
  final int stock;
  final bool active;
  Product(this.id, this.name, this.desc, this.category, this.image, this.price, this.stock, this.active);
  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Product(d.id, m['name'] ?? '', m['desc'] ?? '', m['category'] ?? '', m['image'] ?? '',
        (m['price'] ?? 0).toDouble(), (m['stock'] ?? 0).toInt(), m['active'] ?? true);
  }
}
