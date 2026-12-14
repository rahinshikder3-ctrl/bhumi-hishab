import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/business_note_model.dart';
import '../models/customer_model.dart';
import '../models/product_model.dart';
import '../models/transaction_model.dart';

class ShopFirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  // ==================== CUSTOMERS & SUPPLIERS ====================

  Stream<List<CustomerModel>> watchCustomers(String uid) {
    return _userDoc(uid)
        .collection('customers')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(CustomerModel.fromFirestore).toList());
  }

  Stream<CustomerModel?> watchSingleCustomer(String uid, String customerId) {
    return _userDoc(uid)
        .collection('customers')
        .doc(customerId)
        .snapshots()
        .map((doc) => doc.exists ? CustomerModel.fromFirestore(doc) : null);
  }

  /// Adds a Customer or Supplier with optional Opening Balance (পূর্বের বাকি / জের)
  Future<void> addCustomer({
    required String uid,
    required String name,
    required String phone,
    String type = 'customer', // 'customer' | 'supplier'
    double openingBalance = 0.0,
    String? address,
    String? photoBase64,
  }) async {
    final signedOpening = type == 'supplier' ? -openingBalance.abs() : openingBalance.abs();
    final batch = _db.batch();
    final custRef = _userDoc(uid).collection('customers').doc();

    batch.set(custRef, {
      'name': name.trim(),
      'phone': phone.trim(),
      'type': type,
      'balance': signedOpening,
      'address': address?.trim(),
      'photoBase64': photoBase64,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (openingBalance.abs() > 0) {
      final txRef = _userDoc(uid).collection('transactions').doc();
      batch.set(txRef, {
        'category': type == 'supplier' ? 'due_get' : 'due_give',
        'amount': openingBalance.abs(),
        'customerId': custRef.id,
        'customerName': name.trim(),
        'note': 'পূর্বের বাকি (জের)',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> updateCustomer({
    required String uid,
    required String customerId,
    required String name,
    required String phone,
    required String type,
    String? address,
    String? photoBase64,
  }) {
    return _userDoc(uid).collection('customers').doc(customerId).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'type': type,
      'address': address?.trim(),
      'photoBase64': photoBase64,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCustomerDueSettings({
    required String uid,
    required String customerId,
    required DateTime dueDate,
    required bool notifyDue,
    required bool smsSelf,
    required bool smsCustomer,
  }) {
    return _userDoc(uid).collection('customers').doc(customerId).update({
      'dueDate': Timestamp.fromDate(dueDate),
      'notifyDue': notifyDue,
      'smsSelf': smsSelf,
      'smsCustomer': smsCustomer,
    });
  }

  Future<void> deleteCustomer(String uid, String customerId) {
    return _userDoc(uid).collection('customers').doc(customerId).delete();
  }

  Stream<List<TransactionModel>> watchCustomerTransactions(String uid, String customerId) {
    return _userDoc(uid)
        .collection('transactions')
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(TransactionModel.fromFirestore).toList());
  }

  Future<void> addLedgerTransaction({
    required String uid,
    required CustomerModel customer,
    required bool isGive,
    required double amount,
    String note = '',
    bool deductSmsCredit = false,
    DateTime? date,
  }) async {
    final userRef = _userDoc(uid);
    final customerRef = userRef.collection('customers').doc(customer.id);
    final txRef = userRef.collection('transactions').doc();

    await _db.runTransaction((tx) async {
      final custSnap = await tx.get(customerRef);
      final currentBalance = (custSnap.data()?['balance'] as num?)?.toDouble() ?? 0.0;
      final newBalance = isGive ? currentBalance + amount : currentBalance - amount;

      tx.update(customerRef, {
        'balance': newBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(txRef, {
        'category': isGive ? 'due_give' : 'due_get',
        'amount': amount,
        'customerId': customer.id,
        'customerName': customer.name,
        'note': note.trim(),
        'smsSent': deductSmsCredit,
        'createdAt': date != null
            ? Timestamp.fromDate(date)
            : FieldValue.serverTimestamp(),
      });

      if (deductSmsCredit) {
        tx.update(userRef, {'smsCredits': FieldValue.increment(-1)});
      }
    });
  }

  // ==================== CASHBOX / SALES / EXPENSE ====================

  Stream<List<TransactionModel>> watchRecentTransactions(String uid, {int limit = 50}) {
    return _userDoc(uid)
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(TransactionModel.fromFirestore).toList());
  }

  Future<void> addCashTransaction({
    required String uid,
    required String category,
    required double amount,
    String note = '',
  }) {
    return _userDoc(uid).collection('transactions').add({
      'category': category,
      'amount': amount,
      'customerId': null,
      'customerName': null,
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ==================== STOCK / INVENTORY ====================

  Stream<List<ProductModel>> watchProducts(String uid) {
    return _userDoc(uid)
        .collection('products')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ProductModel.fromFirestore).toList());
  }

  Future<void> saveProduct({
    required String uid,
    String? productId,
    required String name,
    required double buyPrice,
    required double sellPrice,
    required int stockQty,
    String unit = 'pcs',
  }) {
    final data = {
      'name': name.trim(),
      'buyPrice': buyPrice,
      'sellPrice': sellPrice,
      'stockQty': stockQty,
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final col = _userDoc(uid).collection('products');
    return productId == null ? col.add(data) : col.doc(productId).update(data);
  }

  Future<void> adjustStock(String uid, String productId, int delta) {
    return _userDoc(uid).collection('products').doc(productId).update({
      'stockQty': FieldValue.increment(delta),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==================== BUSINESS NOTES (ব্যবসার নোট) ====================

  Stream<List<BusinessNoteModel>> watchNotes(String uid) {
    return _userDoc(uid)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(BusinessNoteModel.fromFirestore).toList());
  }

  Future<void> addNote(String uid, String title, String content) {
    return _userDoc(uid).collection('notes').add({
      'title': title.trim(),
      'content': content.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteNote(String uid, String noteId) {
    return _userDoc(uid).collection('notes').doc(noteId).delete();
  }

  // ==================== MULTI-BUSINESS & BACKUP ====================

  Future<void> addBusiness(String uid, String newShopName) {
    return _userDoc(uid).update({
      'shops': FieldValue.arrayUnion([newShopName.trim()]),
      'shopName': newShopName.trim(),
    });
  }

  Future<void> switchBusiness(String uid, String shopName) {
    return _userDoc(uid).update({'shopName': shopName});
  }

  Future<void> refreshFromServer(String uid) async {
    await _userDoc(uid).collection('customers').get(const GetOptions(source: Source.server));
  }

  Future<void> markBackupNow(String uid) {
    return _userDoc(uid).update({'lastBackupAt': FieldValue.serverTimestamp()});
  }
}
