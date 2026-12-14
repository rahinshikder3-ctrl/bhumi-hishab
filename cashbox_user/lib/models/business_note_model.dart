import 'package:cloud_firestore/cloud_firestore.dart';

class BusinessNoteModel {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;

  const BusinessNoteModel({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
  });

  factory BusinessNoteModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return BusinessNoteModel(
      id: doc.id,
      title: d['title'] ?? '',
      content: d['content'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
