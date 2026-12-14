import 'package:cloud_firestore/cloud_firestore.dart';

class BannerAdModel {
  final String id;
  final String title;
  final String imageUrl;
  final String clickUrl;
  final bool active;
  final DateTime createdAt;

  const BannerAdModel({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.clickUrl,
    this.active = true,
    required this.createdAt,
  });

  factory BannerAdModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return BannerAdModel(
      id: doc.id,
      title: d['title'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      clickUrl: d['clickUrl'] ?? '',
      active: d['active'] ?? true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
