import 'package:flutter/foundation.dart';
import '../core/services/repo_manager.dart';
import '../core/services/transaction_service.dart';
import '../core/utils/exceptions.dart';
import '../core/utils/secret_hasher.dart';
import '../core/utils/validators.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/recipient.dart';
import '../models/transaction_model.dart';

class DataProvider extends ChangeNotifier {
  DataProvider(this._repos, this._tx);
  final RepoManager _repos;
  final TransactionService _tx;

  double balance = 0;
  List<TransactionModel> transactions = [];
  List<Recipient> recipients = [];
  List<AppNotification> notifications = [];
  bool loading = false;
  bool balanceHidden = false;
  DateTime? _notificationsSeenAt;
  String? _uid;

  List<TransactionModel> get recentTransactions => transactions.take(5).toList();
  List<Recipient> get recentRecipients => recipients.take(8).toList();
  int get unreadNotifications {
    final seen = _notificationsSeenAt;
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    return notifications.where((n) => n.time.isAfter(cutoff) && (seen == null || n.time.isAfter(seen))).length;
  }

  void syncUser(AppUser? u) {
    if (u?.uid == _uid) return;
    _uid = u?.uid;
    if (u == null) {
      balance = 0; transactions = []; recipients = []; notifications = [];
      notifyListeners();
    } else {
      load();
    }
  }

  Future<void> load() async {
    final repo = _repos.current;
    loading = true;
    notifyListeners();
    try {
      balance = await repo.getBalance();
      transactions = await repo.getTransactions();
      recipients = await repo.getRecipients();
      notifications = await repo.getNotifications();
    } catch (_) {/* keep last known data */} finally {
      loading = false;
      notifyListeners();
    }
  }

  TransactionModel? byId(String id) {
    for (final t in transactions) {
      if (t.id == id) return t;
    }
    return null;
  }

  void toggleBalance() { balanceHidden = !balanceHidden; notifyListeners(); }
  void markNotificationsSeen() { _notificationsSeenAt = DateTime.now(); notifyListeners(); }

  Future<TransactionModel> executeTransaction(TransactionRequest req, String pin) async {
    final tx = await _tx.execute(req, pin);
    await load();
    return tx;
  }

  Future<Recipient> addRecipient(String name, String phone) async {
    final n = PhoneUtils.normalize(phone);
    if (Validators.name(name) != null) throw const AppException('val_name_short');
    if (!PhoneUtils.isValid(n)) throw const AppException('val_phone_invalid');
    final r = await _repos.current.addRecipient(name, n);
    recipients = await _repos.current.getRecipients();
    notifyListeners();
    return r;
  }

  Future<void> changePin(String current, String next) async {
    if (!await _tx.verifyPin(current)) throw const AppException('err_wrong_pin');
    await _repos.current.setPinHash(SecretHasher.hash(next));
  }

  Future<void> resetDemo() async {
    await _repos.demo.resetDemoData();
    await load();
  }
}
