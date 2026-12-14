import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String type; // 'customer' | 'supplier' | 'employee'
  /// Positive = দোকানদার পাবে (Receivable), Negative = দোকানদার দেবে (Payable)
  final double balance;
  final String? address;
  final DateTime updatedAt;
  final DateTime? dueDate;
  final bool notifyDue;
  final bool smsSelf;
  final bool smsCustomer;
  final String? photoBase64;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.type = 'customer',
    this.balance = 0.0,
    this.address,
    required this.updatedAt,
    this.dueDate,
    this.notifyDue = false,
    this.smsSelf = false,
    this.smsCustomer = false,
    this.photoBase64,
  });

  String get typeLabelBn {
    if (type == 'supplier') return 'সাপ্লায়ার';
    if (type == 'employee') return 'কর্মচারী';
    return 'কাস্টমার';
  }

  factory CustomerModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return CustomerModel(
      id: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      type: data['type'] ?? 'customer',
      balance: (data['balance'] as num?)?.toDouble() ?? 0.0,
      address: data['address'],
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dueDate: (data['dueDate'] as Timestamp?)?.toDate(),
      notifyDue: data['notifyDue'] ?? false,
      smsSelf: data['smsSelf'] ?? false,
      smsCustomer: data['smsCustomer'] ?? false,
      photoBase64: data['photoBase64'],
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'type': type,
        'balance': balance,
        'address': address,
        'updatedAt': Timestamp.fromDate(updatedAt),
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
        'notifyDue': notifyDue,
        'smsSelf': smsSelf,
        'smsCustomer': smsCustomer,
        'photoBase64': photoBase64,
      };
}
