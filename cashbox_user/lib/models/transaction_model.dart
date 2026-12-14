import 'package:cloud_firestore/cloud_firestore.dart';

/// Transaction categories:
/// - 'due_give'  : দিলাম / বাকি (customer owes shopkeeper more)
/// - 'due_get'   : পেলাম / জমা (customer paid back)
/// - 'cash_sale' : নগদ বেচাকেনা
/// - 'income'    : অন্যান্য আয়
/// - 'expense'   : খরচ / ব্যয়
class TransactionModel {
  final String id;
  final String category;
  final double amount;
  final String? customerId;
  final String? customerName;
  final String note;
  final DateTime createdAt;

  const TransactionModel({
    required this.id,
    required this.category,
    required this.amount,
    this.customerId,
    this.customerName,
    this.note = '',
    required this.createdAt,
  });

  bool get isCashIn => category == 'due_get' || category == 'cash_sale' || category == 'income';

  factory TransactionModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return TransactionModel(
      id: doc.id,
      category: data['category'] ?? 'cash_sale',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      customerId: data['customerId'],
      customerName: data['customerName'],
      note: data['note'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'category': category,
        'amount': amount,
        'customerId': customerId,
        'customerName': customerName,
        'note': note,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
