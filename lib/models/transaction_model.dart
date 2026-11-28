import 'package:uuid/uuid.dart';

enum TxType { sendMoney, billPayment, mobileRecharge }

enum TxStatus { successful, pending, failed }

extension TxTypeX on TxType {
  String get labelKey => switch (this) {
        TxType.sendMoney => 'type_send',
        TxType.billPayment => 'type_bill',
        TxType.mobileRecharge => 'type_recharge',
      };
}

extension TxStatusX on TxStatus {
  String get labelKey => switch (this) {
        TxStatus.successful => 'status_successful',
        TxStatus.pending => 'status_pending',
        TxStatus.failed => 'status_failed',
      };
}

/// A request to move money. The [idempotencyKey] is created once per request
/// object, so a double-tap or retry can never create a duplicate transaction.
class TransactionRequest {
  final TxType type;
  final double amount;
  final String recipientName;
  final String? recipientPhone;
  final String? description;
  final Map<String, String> meta;
  final String idempotencyKey;

  TransactionRequest({
    required this.type,
    required this.amount,
    required this.recipientName,
    this.recipientPhone,
    this.description,
    this.meta = const {},
    String? idempotencyKey,
  }) : idempotencyKey = idempotencyKey ?? const Uuid().v4();
}

class TransactionModel {
  final String id, userId, reference, recipientName;
  final String? recipientPhone, description;
  final TxType type;
  final double amount;
  final TxStatus status;
  final DateTime timestamp;
  final Map<String, String> meta;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.recipientName,
    this.recipientPhone,
    this.description,
    required this.status,
    required this.timestamp,
    required this.reference,
    this.meta = const {},
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'type': type.name,
        'amount': amount,
        'recipientName': recipientName,
        'recipientPhone': recipientPhone,
        'description': description,
        'status': status.name,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'reference': reference,
        'meta': meta,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> m) => TransactionModel(
        id: (m['id'] ?? '') as String,
        userId: (m['userId'] ?? '') as String,
        type: TxType.values.firstWhere((e) => e.name == m['type'], orElse: () => TxType.sendMoney),
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        recipientName: (m['recipientName'] ?? '') as String,
        recipientPhone: m['recipientPhone'] as String?,
        description: m['description'] as String?,
        status: TxStatus.values.firstWhere((e) => e.name == m['status'], orElse: () => TxStatus.successful),
        timestamp: DateTime.fromMillisecondsSinceEpoch((m['timestamp'] as num?)?.toInt() ?? 0),
        reference: (m['reference'] ?? '') as String,
        meta: ((m['meta'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), v.toString())),
      );
}
