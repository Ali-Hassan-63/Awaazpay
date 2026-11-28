import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/exceptions.dart';
import '../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/recipient.dart';
import '../models/transaction_model.dart';
import 'data_repository.dart';

/// Firebase Auth + Cloud Firestore implementation. Only constructed when
/// Firebase initialised successfully (google-services.json present).
class FirebaseRepository implements DataRepository {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) throw const AppException('err_not_signed_in');
    return u.uid;
  }

  AppException _map(FirebaseException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return const AppException('err_invalid_credentials');
      case 'email-already-in-use':
        return const AppException('err_email_in_use');
      case 'weak-password':
        return const AppException('err_weak_password');
      case 'network-request-failed':
        return const AppException('err_network');
      case 'requires-recent-login':
        return const AppException('err_recent_login');
      case 'permission-denied':
        return const AppException('err_permission');
      default:
        return const AppException('err_generic');
    }
  }

  @override
  Future<AppUser?> currentUser() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _db.collection('users').doc(u.uid).get();
    if (!doc.exists) {
      return AppUser(uid: u.uid, name: u.displayName ?? '', email: u.email ?? '', phone: '', createdAt: DateTime.now());
    }
    return AppUser.fromMap({...doc.data()!, 'uid': u.uid});
  }

  @override
  Future<AppUser> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return (await currentUser())!;
    } on FirebaseException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<AppUser> register({
    required String name, required String email, required String phone,
    required String password, required String language, required String pinHash,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final uid = cred.user!.uid;
      await cred.user!.updateDisplayName(name.trim());
      final user = AppUser(uid: uid, name: name.trim(), email: email.trim(), phone: phone, language: language, createdAt: DateTime.now());
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), {...user.toMap(), 'pinHash': pinHash});
      batch.set(_db.collection('wallets').doc(uid), {
        'userId': uid,
        'balance': AppConstants.startingBalance, // simulated starter balance
        'currency': 'PKR',
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      await batch.commit();
      return user;
    } on FirebaseException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<void> logout() => _auth.signOut();

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    try {
      await _db.collection('users').doc(_uid).set(user.toMap(), SetOptions(merge: true));
      return user;
    } on FirebaseException catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<void> changePassword({required String current, required String next}) async {
    try {
      final u = _auth.currentUser!;
      await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: current));
      await u.updatePassword(next);
    } on FirebaseException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        throw const AppException('err_wrong_password');
      }
      throw _map(e);
    }
  }

  @override
  Future<String?> getPinHash() async {
    final d = await _db.collection('users').doc(_uid).get();
    return d.data()?['pinHash'] as String?;
  }

  @override
  Future<void> setPinHash(String hash) =>
      _db.collection('users').doc(_uid).set({'pinHash': hash}, SetOptions(merge: true));

  @override
  Future<double> getBalance() async {
    final d = await _db.collection('wallets').doc(_uid).get();
    return (d.data()?['balance'] as num?)?.toDouble() ?? 0;
  }

  @override
  Future<List<TransactionModel>> getTransactions() async {
    final q = await _db
        .collection('transactions')
        .where('userId', isEqualTo: _uid)
        .orderBy('timestamp', descending: true)
        .limit(200)
        .get();
    return q.docs.map((d) => TransactionModel.fromMap(d.data())).toList();
  }

  @override
  Future<List<Recipient>> getRecipients() async {
    final q = await _db.collection('recipients').where('userId', isEqualTo: _uid).get();
    final list = q.docs.map((d) => Recipient.fromMap({...d.data(), 'id': d.id})).toList();
    list.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
    return list;
  }

  @override
  Future<Recipient> addRecipient(String name, String phone) async {
    final ref = _db.collection('recipients').doc();
    final r = Recipient(id: ref.id, name: name.trim(), phone: phone, lastUsed: DateTime.now());
    await ref.set({...r.toMap(), 'userId': _uid});
    return r;
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    final q = await _db
        .collection('notifications')
        .where('userId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .limit(30)
        .get();
    return q.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList();
  }

  @override
  Future<TransactionModel> executeTransaction(TransactionRequest req) async {
    final uid = _uid;
    final txRef = _db.collection('transactions').doc(req.idempotencyKey);
    final walletRef = _db.collection('wallets').doc(uid);
    try {
      return await _db.runTransaction<TransactionModel>((t) async {
        final existing = await t.get(txRef);
        if (existing.exists) return TransactionModel.fromMap(existing.data()!); // duplicate protection
        final w = await t.get(walletRef);
        final bal = (w.data()?['balance'] as num?)?.toDouble() ?? 0;
        if (bal < req.amount) {
          throw AppException('err_insufficient', {'balance': Fmt.pkr(bal)});
        }
        final now = DateTime.now();
        final rnd = Random().nextInt(900000) + 100000;
        final tx = TransactionModel(
          id: req.idempotencyKey,
          userId: uid,
          type: req.type,
          amount: req.amount,
          recipientName: req.recipientName,
          recipientPhone: req.recipientPhone,
          description: req.description,
          status: TxStatus.successful,
          timestamp: now,
          reference: 'AWP${DateFormat('yyMMdd').format(now)}$rnd',
          meta: req.meta,
        );
        t.update(walletRef, {'balance': bal - req.amount, 'updatedAt': now.millisecondsSinceEpoch});
        t.set(txRef, tx.toMap());
        t.set(_db.collection('notifications').doc(), AppNotification(
          id: '', title: 'Payment successful', body: '${Fmt.pkr(req.amount)} - ${req.recipientName}', time: now,
        ).toMap(uid));
        return tx;
      });
    } on FirebaseException catch (e) {
      throw _map(e);
    }
  }
}
