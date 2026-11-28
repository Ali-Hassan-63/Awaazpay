import 'dart:convert';
import 'dart:math';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/exceptions.dart';
import '../core/utils/formatters.dart';
import '../core/utils/secret_hasher.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/recipient.dart';
import '../models/transaction_model.dart';
import 'data_repository.dart';

/// Fully local, persistent, simulated backend. Works with no Firebase.
class DemoRepository implements DataRepository {
  DemoRepository(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'demo_state_v1';
  static const demoUid = 'demo-user-001';
  Map<String, dynamic>? _s;

  Map<String, dynamic> get _state => _s ??= _load();

  Map<String, dynamic> _load() {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        return jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    return _seed();
  }

  Future<void> _save() => _prefs.setString(_key, jsonEncode(_state));

  Map<String, dynamic> _seed({bool loggedIn = false}) {
    final now = DateTime.now();
    int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;
    Map<String, dynamic> tx(String id, TxType t, double amt, String name, String? phone, TxStatus st, int ts,
            {String? desc, Map<String, String> meta = const {}}) =>
        TransactionModel(
          id: id, userId: demoUid, type: t, amount: amt, recipientName: name, recipientPhone: phone,
          description: desc, status: st, timestamp: DateTime.fromMillisecondsSinceEpoch(ts),
          reference: 'AWP${DateFormat('yyMMdd').format(DateTime.fromMillisecondsSinceEpoch(ts))}${id.substring(id.length - 6)}',
          meta: meta,
        ).toMap();
    return {
      'loggedIn': loggedIn,
      'user': AppUser(
        uid: demoUid, name: 'Ahmed Khan', email: AppConstants.demoEmail, phone: AppConstants.demoPhone,
        language: 'en', createdAt: now.subtract(const Duration(days: 90)),
      ).toMap(),
      'passwordHash': SecretHasher.hash(AppConstants.demoPassword),
      'pinHash': SecretHasher.hash(AppConstants.demoPin),
      'balance': AppConstants.startingBalance,
      'recipients': [
        Recipient(id: 'r1', name: 'Ali', phone: '03211234567', lastUsed: now.subtract(const Duration(days: 1))).toMap(),
        Recipient(id: 'r2', name: 'Ahmed', phone: '03331234567', lastUsed: now.subtract(const Duration(days: 7))).toMap(),
        Recipient(id: 'r3', name: 'Sara', phone: '03451234567', lastUsed: now.subtract(const Duration(hours: 6))).toMap(),
        Recipient(id: 'r4', name: 'Usman', phone: '03101234567', lastUsed: now.subtract(const Duration(days: 4))).toMap(),
      ],
      'transactions': [
        tx('TXN-100001-000001', TxType.sendMoney, 2000, 'Sara', '03451234567', TxStatus.pending, ago(const Duration(hours: 6)), desc: 'Lunch'),
        tx('TXN-100002-000002', TxType.sendMoney, 1500, 'Ali', '03211234567', TxStatus.successful, ago(const Duration(days: 1)), desc: 'Books'),
        tx('TXN-100003-000003', TxType.mobileRecharge, 300, '03001234567', '03001234567', TxStatus.successful, ago(const Duration(days: 2)), meta: {'network': 'jazz'}),
        tx('TXN-100004-000004', TxType.billPayment, 4850, 'LESCO (Simulated)', null, TxStatus.successful, ago(const Duration(days: 3)), meta: {'category': 'electricity', 'reference': '11223344556677', 'customer': 'Ahmed Khan'}),
        tx('TXN-100005-000005', TxType.sendMoney, 5000, 'Usman', '03101234567', TxStatus.failed, ago(const Duration(days: 4)), desc: 'Rent share'),
        tx('TXN-100006-000006', TxType.billPayment, 650, 'WASA (Simulated)', null, TxStatus.successful, ago(const Duration(days: 5)), meta: {'category': 'water', 'reference': '9900112233', 'customer': 'Ahmed Khan'}),
        tx('TXN-100007-000007', TxType.sendMoney, 800, 'Ahmed', '03331234567', TxStatus.successful, ago(const Duration(days: 7))),
        tx('TXN-100008-000008', TxType.billPayment, 1920, 'SNGPL (Simulated)', null, TxStatus.successful, ago(const Duration(days: 10)), meta: {'category': 'gas', 'reference': '5566778899', 'customer': 'Ahmed Khan'}),
      ],
    };
  }

  // ---- auth -------------------------------------------------------------
  AppUser get _user => AppUser.fromMap(Map<String, dynamic>.from(_state['user'] as Map));

  @override
  Future<AppUser?> currentUser() async => _state['loggedIn'] == true ? _user : null;

  Future<AppUser> loginDemo() async {
    if (_user.email != AppConstants.demoEmail) _s = _seed();
    _state['loggedIn'] = true;
    await _save();
    return _user;
  }

  @override
  Future<AppUser> login(String email, String password) async {
    final u = _user;
    if (email.trim().toLowerCase() != u.email.toLowerCase() ||
        !SecretHasher.verify(password, _state['passwordHash'] as String)) {
      throw const AppException('err_invalid_credentials');
    }
    _state['loggedIn'] = true;
    await _save();
    return u;
  }

  @override
  Future<AppUser> register({
    required String name, required String email, required String phone,
    required String password, required String language, required String pinHash,
  }) async {
    final fresh = _seed(loggedIn: true);
    fresh['user'] = AppUser(
      uid: 'local-${Random().nextInt(1 << 30)}', name: name.trim(), email: email.trim(),
      phone: phone, language: language, createdAt: DateTime.now(),
    ).toMap();
    fresh['passwordHash'] = SecretHasher.hash(password);
    fresh['pinHash'] = pinHash;
    fresh['transactions'] = <dynamic>[];
    _s = fresh;
    await _save();
    return _user;
  }

  @override
  Future<void> logout() async {
    _state['loggedIn'] = false;
    await _save();
  }

  @override
  Future<void> resetPassword(String email) async {} // simulated

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    _state['user'] = user.toMap();
    await _save();
    return user;
  }

  @override
  Future<void> changePassword({required String current, required String next}) async {
    if (!SecretHasher.verify(current, _state['passwordHash'] as String)) {
      throw const AppException('err_wrong_password');
    }
    _state['passwordHash'] = SecretHasher.hash(next);
    await _save();
  }

  @override
  Future<String?> getPinHash() async => _state['pinHash'] as String?;

  @override
  Future<void> setPinHash(String hash) async {
    _state['pinHash'] = hash;
    await _save();
  }

  // ---- data -------------------------------------------------------------
  @override
  Future<double> getBalance() async => (_state['balance'] as num).toDouble();

  List<TransactionModel> get _txs => ((_state['transactions'] as List?) ?? [])
      .map((e) => TransactionModel.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  @override
  Future<List<TransactionModel>> getTransactions() async =>
      _txs..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  List<Recipient> get _recipients => ((_state['recipients'] as List?) ?? [])
      .map((e) => Recipient.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  @override
  Future<List<Recipient>> getRecipients() async =>
      _recipients..sort((a, b) => b.lastUsed.compareTo(a.lastUsed));

  @override
  Future<Recipient> addRecipient(String name, String phone) async {
    final r = Recipient(id: 'r${DateTime.now().millisecondsSinceEpoch}', name: name.trim(), phone: phone, lastUsed: DateTime.now());
    (_state['recipients'] as List).add(r.toMap());
    await _save();
    return r;
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    final list = (await getTransactions()).take(6).map((t) => AppNotification(
          id: t.id,
          title: t.status == TxStatus.failed ? 'Payment failed' : t.status == TxStatus.pending ? 'Payment pending' : 'Payment successful',
          body: '${Fmt.pkr(t.amount)} - ${t.recipientName}',
          time: t.timestamp,
        )).toList();
    list.add(AppNotification(id: 'welcome', title: 'Welcome to AwaazPay', body: 'This is a simulated demo wallet. No real money is used.', time: _user.createdAt));
    return list;
  }

  @override
  Future<TransactionModel> executeTransaction(TransactionRequest req) async {
    final existing = _txs.where((t) => t.meta['idempotencyKey'] == req.idempotencyKey);
    if (existing.isNotEmpty) return existing.first; // duplicate protection
    final balance = (_state['balance'] as num).toDouble();
    if (balance < req.amount) {
      throw AppException('err_insufficient', {'balance': Fmt.pkr(balance)});
    }
    final now = DateTime.now();
    final rnd = Random().nextInt(900000) + 100000;
    final tx = TransactionModel(
      id: 'TXN-${now.millisecondsSinceEpoch}-$rnd',
      userId: _user.uid,
      type: req.type,
      amount: req.amount,
      recipientName: req.recipientName,
      recipientPhone: req.recipientPhone,
      description: req.description,
      status: TxStatus.successful,
      timestamp: now,
      reference: 'AWP${DateFormat('yyMMdd').format(now)}$rnd',
      meta: {...req.meta, 'idempotencyKey': req.idempotencyKey},
    );
    _state['balance'] = balance - req.amount;
    (_state['transactions'] as List).add(tx.toMap());
    if (req.type == TxType.sendMoney) {
      final rs = (_state['recipients'] as List).cast<Map>();
      for (final r in rs) {
        if ((r['phone'] == req.recipientPhone) || (r['name'] as String).toLowerCase() == req.recipientName.toLowerCase()) {
          r['lastUsed'] = now.millisecondsSinceEpoch;
        }
      }
    }
    await _save();
    return tx;
  }

  Future<void> resetDemoData() async {
    final wasLoggedIn = _state['loggedIn'] == true;
    _s = _seed(loggedIn: wasLoggedIn);
    await _save();
  }
}
