import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionRequestModel {
  final String id;
  final String uid;
  final String shopName;
  final String phone;
  final String planType; // 'monthly' | 'yearly'
  final double amount;
  final String paymentMethod; // 'bkash' | 'nagad'
  final String senderNumber;
  final String trxId;
  final String status; // 'pending' | 'approved' | 'rejected'
  final DateTime createdAt;

  const SubscriptionRequestModel({
    required this.id,
    required this.uid,
    required this.shopName,
    required this.phone,
    required this.planType,
    required this.amount,
    required this.paymentMethod,
    required this.senderNumber,
    required this.trxId,
    this.status = 'pending',
    required this.createdAt,
  });

  factory SubscriptionRequestModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SubscriptionRequestModel(
      id: doc.id,
      uid: data['uid'] ?? '',
      shopName: data['shopName'] ?? '',
      phone: data['phone'] ?? '',
      planType: data['planType'] ?? 'monthly',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: data['paymentMethod'] ?? 'bkash',
      senderNumber: data['senderNumber'] ?? '',
      trxId: data['trxId'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'shopName': shopName,
        'phone': phone,
        'planType': planType,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'senderNumber': senderNumber,
        'trxId': trxId,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
