import 'package:cloud_firestore/cloud_firestore.dart';

class AdminFirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUsers() {
    return _db.collection('users').orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> setUserStatus(String uid, String status) {
    return _db.collection('users').doc(uid).update({'status': status});
  }

  Future<void> addSmsCredits(String uid, int credits) {
    return _db.collection('users').doc(uid).update({
      'smsCredits': FieldValue.increment(credits),
    });
  }

  Future<void> updateUserPlan({
    required String uid,
    required String plan,
    DateTime? planExpiry,
  }) {
    return _db.collection('users').doc(uid).update({
      'plan': plan,
      'planExpiry': planExpiry != null ? Timestamp.fromDate(planExpiry) : null,
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPendingPayments() {
    return _db
        .collection('subscription_requests')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> approvePayment({
    required String requestId,
    required String uid,
    required String planType,
  }) async {
    final days = planType == 'yearly' ? 365 : 30;
    final expiry = DateTime.now().add(Duration(days: days));

    final batch = _db.batch();
    batch.update(_db.collection('subscription_requests').doc(requestId), {
      'status': 'approved',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('users').doc(uid), {
      'plan': 'pro',
      'planExpiry': Timestamp.fromDate(expiry),
      'smsCredits': FieldValue.increment(planType == 'yearly' ? 200 : 30),
    });
    await batch.commit();
  }

  Future<void> rejectPayment(String requestId, {String reason = ''}) {
    return _db.collection('subscription_requests').doc(requestId).update({
      'status': 'rejected',
      'rejectReason': reason,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchGlobalConfig() {
    return _db.collection('app_config').doc('global').snapshots();
  }

  Future<void> updateGlobalConfig(Map<String, dynamic> updates) {
    return _db.collection('app_config').doc('global').set(updates, SetOptions(merge: true));
  }

  Future<void> postAnnouncement({
    required String titleBn,
    required String bodyBn,
    required String titleEn,
    required String bodyEn,
  }) async {
    final batch = _db.batch();
    final annRef = _db.collection('announcements').doc();
    final noticeRef = _db.collection('notices').doc();

    batch.set(annRef, {
      'titleBn': titleBn,
      'bodyBn': bodyBn,
      'titleEn': titleEn,
      'bodyEn': bodyEn,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(noticeRef, {
      'title': titleBn.trim().isNotEmpty ? titleBn.trim() : titleEn.trim(),
      'body': bodyBn.trim().isNotEmpty ? bodyBn.trim() : bodyEn.trim(),
      'type': 'notice',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
