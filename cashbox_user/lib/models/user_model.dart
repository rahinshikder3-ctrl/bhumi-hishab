import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String shopName;
  final List<String> shops;
  final String phone;
  final String email;
  final String status; // 'active' | 'blocked'
  final String plan;   // 'free' | 'trial' | 'pro'
  final int trialDaysLeft;
  final int smsCredits;
  final DateTime? planExpiry;
  final DateTime? lastBackupAt;
  final String language;
  final String? fcmToken;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.shopName,
    this.shops = const [],
    required this.phone,
    required this.email,
    this.status = 'active',
    this.plan = 'trial',
    this.trialDaysLeft = 30,
    this.smsCredits = 10,
    this.planExpiry,
    this.lastBackupAt,
    this.language = 'bn',
    this.fcmToken,
    required this.createdAt,
  });

  bool get isBlocked => status == 'blocked';

  bool get isProActive {
    if (plan == 'trial' && trialDaysLeft > 0) return true;
    if (plan != 'pro') return false;
    if (planExpiry == null) return true;
    return planExpiry!.isAfter(DateTime.now());
  }

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final shop = data['shopName'] ?? '';
    final rawShops = (data['shops'] as List?)?.map((e) => e.toString()).toList() ?? [];
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      shopName: shop,
      shops: rawShops.isEmpty && shop.isNotEmpty ? [shop] : rawShops,
      phone: data['phone'] ?? '',
      email: data['email'] ?? '',
      status: data['status'] ?? 'active',
      plan: data['plan'] ?? 'trial',
      trialDaysLeft: (data['trialDaysLeft'] as num?)?.toInt() ?? 30,
      smsCredits: (data['smsCredits'] as num?)?.toInt() ?? 10,
      planExpiry: (data['planExpiry'] as Timestamp?)?.toDate(),
      lastBackupAt: (data['lastBackupAt'] as Timestamp?)?.toDate(),
      language: data['language'] ?? 'bn',
      fcmToken: data['fcmToken'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'shopName': shopName,
        'shops': shops.isEmpty ? [shopName] : shops,
        'phone': phone,
        'email': email,
        'status': status,
        'plan': plan,
        'trialDaysLeft': trialDaysLeft,
        'smsCredits': smsCredits,
        'planExpiry': planExpiry != null ? Timestamp.fromDate(planExpiry!) : null,
        'lastBackupAt': lastBackupAt != null ? Timestamp.fromDate(lastBackupAt!) : null,
        'language': language,
        'fcmToken': fcmToken,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
