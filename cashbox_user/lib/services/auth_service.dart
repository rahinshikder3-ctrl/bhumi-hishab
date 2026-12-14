import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const _keyLastActive = 'cashbox_last_active_ms';
  static const _keySavedEmail = 'cashbox_saved_email';
  static const _keySavedPass = 'cashbox_saved_pass';
  static const _keyRememberMe = 'cashbox_remember_me';

  /// Auto-logout after 24 hours of inactivity
  static const Duration sessionTimeout = Duration(hours: 24);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> markActiveNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastActive, DateTime.now().millisecondsSinceEpoch);
  }

  /// Returns true if session expired and user was signed out
  Future<bool> checkSessionTimeout() async {
    if (_auth.currentUser == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_keyLastActive);
    if (lastMs == null) {
      await markActiveNow();
      return false;
    }
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastMs;
    if (elapsed > sessionTimeout.inMilliseconds) {
      await _auth.signOut();
      await prefs.remove(_keyLastActive);
      return true;
    }
    await markActiveNow();
    return false;
  }

  Future<void> saveCredentials({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRememberMe, remember);
    if (remember) {
      await prefs.setString(_keySavedEmail, email.trim());
      await prefs.setString(_keySavedPass, password);
    } else {
      await prefs.remove(_keySavedEmail);
      await prefs.remove(_keySavedPass);
    }
  }

  Future<Map<String, dynamic>> loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'remember': prefs.getBool(_keyRememberMe) ?? true,
      'email': prefs.getString(_keySavedEmail) ?? '',
      'password': prefs.getString(_keySavedPass) ?? '',
    };
  }

  Future<UserCredential> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await markActiveNow();
    return cred;
  }

  Future<UserCredential> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final cred = await _auth.signInWithProvider(provider);
    final u = cred.user;
    if (u != null) {
      final doc = await _db.collection('users').doc(u.uid).get();
      if (!doc.exists) {
        final newUser = UserModel(
          uid: u.uid,
          name: (u.displayName ?? '').trim().isEmpty ? 'দোকানদার' : u.displayName!.trim(),
          shopName: (u.displayName ?? '').trim().isEmpty ? 'আমার ব্যবসা' : u.displayName!.trim(),
          phone: u.phoneNumber ?? '',
          email: u.email ?? '',
          status: 'active',
          plan: 'free',
          language: 'bn',
          createdAt: DateTime.now(),
        );
        await _db.collection('users').doc(u.uid).set(newUser.toMap());
      }
    }
    await markActiveNow();
    return cred;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserCredential> registerShop({
    required String name,
    required String shopName,
    required String phone,
    required String email,
    required String password,
    String language = 'bn',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = UserModel(
      uid: cred.user!.uid,
      name: name.trim(),
      shopName: shopName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      status: 'active',
      plan: 'free',
      language: language,
      createdAt: DateTime.now(),
    );

    await _db.collection('users').doc(user.uid).set(user.toMap());
    await markActiveNow();
    return cred;
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLastActive);
    await _auth.signOut();
  }
}
