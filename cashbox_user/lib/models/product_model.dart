import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final double buyPrice;
  final double sellPrice;
  final int stockQty;
  final String unit; // 'pcs', 'kg', 'litre', etc.
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.buyPrice,
    required this.sellPrice,
    required this.stockQty,
    this.unit = 'pcs',
    required this.updatedAt,
  });

  double get stockValue => buyPrice * stockQty;

  factory ProductModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ProductModel(
      id: doc.id,
      name: data['name'] ?? '',
      buyPrice: (data['buyPrice'] as num?)?.toDouble() ?? 0.0,
      sellPrice: (data['sellPrice'] as num?)?.toDouble() ?? 0.0,
      stockQty: (data['stockQty'] as num?)?.toInt() ?? 0,
      unit: data['unit'] ?? 'pcs',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'buyPrice': buyPrice,
        'sellPrice': sellPrice,
        'stockQty': stockQty,
        'unit': unit,
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}
