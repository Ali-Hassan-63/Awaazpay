import '../core/utils/validators.dart';

class Intents {
  static const checkBalance = 'check_balance';
  static const sendMoney = 'send_money';
  static const payBill = 'pay_bill';
  static const mobileRecharge = 'mobile_recharge';
  static const transactionHistory = 'transaction_history';
  static const findRecipient = 'find_recipient';
  static const changeLanguage = 'change_language';
  static const cancelTransaction = 'cancel_transaction';
  static const help = 'help';
  static const unknown = 'unknown';

  static const all = {
    checkBalance, sendMoney, payBill, mobileRecharge, transactionHistory,
    findRecipient, changeLanguage, cancelTransaction, help, unknown,
  };
  static const financial = {sendMoney, payBill, mobileRecharge};
}

class VoiceIntent {
  final String intent;
  final String? recipient;
  final double? amount;
  final String currency;
  final String language;
  final String? targetLanguage;
  final bool requiresConfirmation;
  final String? billCategory;
  final String? network;
  final String? phone;
  final String source; // 'gemini' | 'rules'
  final String raw;

  const VoiceIntent({
    required this.intent,
    this.recipient,
    this.amount,
    this.currency = 'PKR',
    this.language = 'en',
    this.targetLanguage,
    this.requiresConfirmation = false,
    this.billCategory,
    this.network,
    this.phone,
    this.source = 'rules',
    this.raw = '',
  });

  VoiceIntent copyWith({String? recipient, double? amount, String? billCategory, String? network, String? phone}) =>
      VoiceIntent(
        intent: intent,
        recipient: recipient ?? this.recipient,
        amount: amount ?? this.amount,
        currency: currency,
        language: language,
        targetLanguage: targetLanguage,
        requiresConfirmation: requiresConfirmation,
        billCategory: billCategory ?? this.billCategory,
        network: network ?? this.network,
        phone: phone ?? this.phone,
        source: source,
        raw: raw,
      );
}

/// Validates untrusted (AI-generated) JSON. Anything out of range is dropped;
/// financial intents ALWAYS require confirmation regardless of what the AI said.
class IntentValidator {
  static const maxAmount = 1000000.0;
  static final _nameRe = RegExp(r"^[\p{L}\p{M} .'\-]{1,40}$", unicode: true);

  static VoiceIntent? validate(Map<String, dynamic> json, {String raw = '', String source = 'gemini'}) {
    final intent = (json['intent'] ?? '').toString().trim().toLowerCase();
    if (!Intents.all.contains(intent)) return null;

    double? amount;
    final a = json['amount'];
    if (a is num) {
      amount = a.toDouble();
    } else if (a is String) {
      amount = double.tryParse(a.replaceAll(',', '').trim());
    }
    if (amount != null && (amount.isNaN || amount.isInfinite || amount <= 0 || amount > maxAmount)) {
      amount = null;
    }

    String? recipient = json['recipient']?.toString().trim();
    if (recipient != null && (recipient.isEmpty || !_nameRe.hasMatch(recipient))) recipient = null;

    String? cat = json['bill_category']?.toString().trim().toLowerCase();
    if (cat != null && !{'electricity', 'gas', 'water', 'internet'}.contains(cat)) cat = null;

    String? net = json['network']?.toString().trim().toLowerCase();
    if (net != null && !{'jazz', 'zong', 'ufone', 'telenor'}.contains(net)) net = null;

    String? phone = json['phone']?.toString();
    if (phone != null) {
      phone = PhoneUtils.normalize(phone);
      if (!PhoneUtils.isValid(phone)) phone = null;
    }

    final lang = json['language'] == 'ur' ? 'ur' : 'en';
    final target = json['target_language'];
    return VoiceIntent(
      intent: intent,
      recipient: recipient,
      amount: amount,
      language: lang,
      targetLanguage: (target == 'ur' || target == 'en') ? target as String : null,
      requiresConfirmation: Intents.financial.contains(intent),
      billCategory: cat,
      network: net,
      phone: phone,
      source: source,
      raw: raw,
    );
  }
}
