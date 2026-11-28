import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/recipient.dart';
import '../models/transaction_model.dart';

/// Abstraction shared by DemoRepository (local) and FirebaseRepository.
abstract class DataRepository {
  Future<AppUser?> currentUser();
  Future<AppUser> login(String email, String password);
  Future<AppUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String language,
    required String pinHash,
  });
  Future<void> logout();
  Future<void> resetPassword(String email);
  Future<AppUser> updateProfile(AppUser user);
  Future<void> changePassword({required String current, required String next});

  Future<String?> getPinHash();
  Future<void> setPinHash(String hash);

  Future<double> getBalance();
  Future<List<TransactionModel>> getTransactions();
  Future<List<Recipient>> getRecipients();
  Future<Recipient> addRecipient(String name, String phone);
  Future<List<AppNotification>> getNotifications();

  /// Atomic + idempotent: must debit the wallet and write the transaction in
  /// one step, and return the existing transaction if [req.idempotencyKey]
  /// was already processed. Throws AppException('err_insufficient').
  Future<TransactionModel> executeTransaction(TransactionRequest req);
}
