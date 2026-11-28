import '../../models/transaction_model.dart';
import '../constants/app_constants.dart';
import '../utils/exceptions.dart';
import '../utils/secret_hasher.dart';
import '../utils/validators.dart';
import 'repo_manager.dart';

/// The ONLY path through which money moves. Voice/AI output is never trusted:
/// every request is re-validated here, the PIN is verified, and the repository
/// performs an atomic, idempotent debit.
class TransactionService {
  TransactionService(this._repos);
  final RepoManager _repos;
  int _failedPins = 0;
  DateTime? _lockedUntil;

  static void validate(TransactionRequest r) {
    if (r.amount.isNaN || r.amount.isInfinite || r.amount <= 0) throw const AppException('err_amount_invalid');
    if (r.amount > AppConstants.maxTransaction) throw const AppException('err_amount_limit');
    if (r.recipientName.trim().isEmpty) throw const AppException('err_recipient_required');
    switch (r.type) {
      case TxType.sendMoney:
        final p = r.recipientPhone;
        if (p != null && p.isNotEmpty && !PhoneUtils.isValid(PhoneUtils.normalize(p))) {
          throw const AppException('err_phone_invalid');
        }
        break;
      case TxType.mobileRecharge:
        if (!PhoneUtils.isValid(PhoneUtils.normalize(r.recipientPhone ?? ''))) throw const AppException('err_phone_invalid');
        if (!AppConstants.networks.contains(r.meta['network'])) throw const AppException('err_network_invalid');
        break;
      case TxType.billPayment:
        if (!AppConstants.billCategories.contains(r.meta['category']) || (r.meta['reference'] ?? '').isEmpty) {
          throw const AppException('err_bill_invalid');
        }
        break;
    }
  }

  Future<bool> verifyPin(String pin) async {
    final lock = _lockedUntil;
    if (lock != null && DateTime.now().isBefore(lock)) throw const AppException('err_pin_locked');
    final stored = await _repos.current.getPinHash();
    if (stored == null || !SecretHasher.verify(pin, stored)) {
      _failedPins++;
      if (_failedPins >= 3) {
        _failedPins = 0;
        _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        throw const AppException('err_pin_locked');
      }
      return false;
    }
    _failedPins = 0;
    return true;
  }

  Future<TransactionModel> execute(TransactionRequest req, String pin) async {
    validate(req);
    if (!await verifyPin(pin)) throw const AppException('err_wrong_pin');
    return _repos.current.executeTransaction(req);
  }
}
