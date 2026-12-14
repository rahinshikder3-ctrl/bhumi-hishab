import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<bool> isUserAdmin(String uid) async {
    final doc = await _db.collection('admins').doc(uid).get();
    return doc.exists;
  }

  Future<void> signInAdmin(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final allowed = await isUserAdmin(cred.user!.uid);
    if (!allowed) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'not-admin',
        message: 'এই অ্যাকাউন্টটির অ্যাডমিন অ্যাক্সেস নেই।',
      );
    }
  }

  Future<void> signOut() => _auth.signOut();
}
