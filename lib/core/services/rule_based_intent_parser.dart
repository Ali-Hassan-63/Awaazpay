import '../../models/voice_intent.dart';
import '../utils/number_parser.dart';

/// Offline fallback: English, Urdu and Roman-Urdu keyword patterns.
class RuleBasedIntentParser {
  static const _cancel = ['cancel', 'abort', 'never mind', 'nevermind', 'منسوخ', 'کینسل'];
  static const _language = ['language', 'زبان', 'اردو میں', 'انگریزی میں', 'انگلش میں'];
  static const _history = ['transaction', 'history', 'recent', 'statement', 'ٹرانزیکشن', 'لین دین', 'ہسٹری', 'حالیہ', 'پچھلے'];
  static const _recharge = ['recharge', 'top up', 'topup', 'top-up', 'load', 'ریچارج', 'ٹاپ اپ', 'موبائل', 'mobile'];
  static const _bill = ['bill', 'بل', 'بجلی', 'electricity', 'گیس', 'پانی', 'internet', 'انٹرنیٹ', 'wifi'];
  static const _send = ['send', 'transfer', 'pay', 'بھیج', 'بھیجو', 'بھیجیں', 'ٹرانسفر', 'bhej', 'bhejo'];
  static const _find = ['find', 'search', 'who is', 'contact', 'recipient', 'ڈھونڈ', 'تلاش', 'نمبر'];
  static const _balance = ['balance', 'بیلنس', 'کتنے پیسے', 'کتنی رقم', 'wallet', 'والٹ'];
  static const _help = ['help', 'مدد', 'what can you do', 'کیا کر سکتے'];

  static const _urduNames = {
    'ahmed': ['احمد'], 'ali': ['علی'], 'sara': ['سارہ', 'سارا'], 'usman': ['عثمان'],
  };
  static const _stop = {
    'my', 'the', 'a', 'an', 'his', 'her', 'mobile', 'phone', 'number', 'rs', 'rupees', 'pkr', 'money',
    'me', 'him', 'them', 'urdu', 'english', 'account', 'wallet', 'bill', 'rupee',
  };

  static bool _has(String text, List<String> tokens, List<String> kws) {
    for (final k in kws) {
      if (k.contains(' ')) {
        if (text.contains(k)) return true;
      } else if (k.length <= 3) {
        if (tokens.contains(k)) return true;
      } else if (tokens.any((t) => t.contains(k))) {
        return true;
      }
    }
    return false;
  }

  static bool isCancel(String raw) {
    final text = NumberParser.normalize(raw);
    return _has(text, text.split(' '), _cancel);
  }

  static String? detectBillCategory(String raw) {
    final text = NumberParser.normalize(raw);
    final t = text.split(' ');
    if (_has(text, t, ['electricity', 'electric', 'بجلی', 'lesco', 'k-electric', 'light'])) return 'electricity';
    if (_has(text, t, ['gas', 'گیس', 'sngpl', 'ssgc'])) return 'gas';
    if (_has(text, t, ['water', 'پانی', 'wasa'])) return 'water';
    if (_has(text, t, ['internet', 'انٹرنیٹ', 'wifi', 'broadband'])) return 'internet';
    return null;
  }

  static String? detectNetwork(String raw) {
    final text = NumberParser.normalize(raw);
    if (text.contains('jazz') || text.contains('جاز')) return 'jazz';
    if (text.contains('zong') || text.contains('زونگ')) return 'zong';
    if (text.contains('ufone') || text.contains('یوفون')) return 'ufone';
    if (text.contains('telenor') || text.contains('ٹیلی نار') || text.contains('ٹیلینار')) return 'telenor';
    return null;
  }

  static String? extractPhone(String raw) {
    final text = NumberParser.normalize(raw);
    final m = RegExp(r'(?<!\d)(?:\+?92|0092|0)?(3\d{9})(?!\d)').firstMatch(text);
    return m == null ? null : '0${m.group(1)}';
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _canonical(String token) {
    for (final e in _urduNames.entries) {
      if (e.value.contains(token)) return _cap(e.key);
    }
    return RegExp(r'[A-Za-z]').hasMatch(token) ? _cap(token) : token;
  }

  static bool _isName(String t) =>
      t.length >= 2 && !NumberParser.isNumberToken(t) && !NumberParser.isCurrencyToken(t) && !_stop.contains(t);

  static String? extractRecipient(String raw, List<String> names) {
    final tokens = NumberParser.tokenize(raw);
    for (final n in names) {
      final ln = n.toLowerCase();
      if (tokens.contains(ln)) return n;
      final al = _urduNames[ln];
      if (al != null && al.any(tokens.contains)) return n;
    }
    final ki = tokens.indexOf('کو');
    if (ki > 0 && _isName(tokens[ki - 1])) return _canonical(tokens[ki - 1]);
    final ti = tokens.indexOf('to');
    if (ti >= 0 && ti + 1 < tokens.length && _isName(tokens[ti + 1])) return _cap(tokens[ti + 1]);
    final si = tokens.indexWhere((t) => t == 'send' || t == 'pay' || t == 'transfer');
    if (si >= 0 && si + 1 < tokens.length && _isName(tokens[si + 1])) return _cap(tokens[si + 1]);
    return null;
  }

  static VoiceIntent parse(String raw, {List<String> recipientNames = const []}) {
    final text = NumberParser.normalize(raw);
    final t = text.split(' ').where((e) => e.isNotEmpty).toList();
    final lang = RegExp(r'[\u0600-\u06FF]').hasMatch(raw) ? 'ur' : 'en';

    String intent = Intents.unknown;
    String? target;
    if (_has(text, t, _cancel)) {
      intent = Intents.cancelTransaction;
    } else if (_has(text, t, _language)) {
      intent = Intents.changeLanguage;
    } else if (_has(text, t, _history)) {
      intent = Intents.transactionHistory;
    } else if (_has(text, t, _recharge)) {
      intent = Intents.mobileRecharge;
    } else if (_has(text, t, _bill)) {
      intent = Intents.payBill;
    } else if (_has(text, t, _send)) {
      intent = Intents.sendMoney;
    } else if (_has(text, t, _find)) {
      intent = Intents.findRecipient;
    } else if (_has(text, t, _balance)) {
      intent = Intents.checkBalance;
    } else if (_has(text, t, _help)) {
      intent = Intents.help;
    }

    if (intent == Intents.changeLanguage) {
      if (text.contains('urdu') || text.contains('اردو')) {
        target = 'ur';
      } else if (text.contains('english') || text.contains('انگریزی') || text.contains('انگلش')) {
        target = 'en';
      }
    }

    final amount = NumberParser.extractAmount(raw);
    return VoiceIntent(
      intent: intent,
      recipient: (intent == Intents.sendMoney || intent == Intents.findRecipient)
          ? extractRecipient(raw, recipientNames)
          : null,
      amount: amount?.toDouble(),
      language: lang,
      targetLanguage: target,
      requiresConfirmation: Intents.financial.contains(intent),
      billCategory: detectBillCategory(raw),
      network: detectNetwork(raw),
      phone: extractPhone(raw),
      source: 'rules',
      raw: raw,
    );
  }
}

class ConfirmationParser {
  static const _yes = ['yes', 'yeah', 'yep', 'yup', 'confirm', 'ok', 'okay', 'proceed', 'continue', 'sure', 'correct',
    'ہاں', 'جی', 'ٹھیک', 'کنفرم', 'ضرور', 'جاری', 'haan', 'han', 'ji'];
  static const _no = ['no', 'nope', 'cancel', 'stop', 'nahi', 'نہیں', 'نا', 'منسوخ', 'کینسل', 'رکو', 'نہ'];

  /// true = yes, false = no, null = unclear.
  static bool? parse(String raw) {
    final text = NumberParser.normalize(raw);
    final t = text.split(' ');
    if (t.any(_no.contains)) return false;
    if (t.any(_yes.contains)) return true;
    if (text.contains('go ahead') || text.contains('do it') || text.contains('کر دو') || text.contains('کر دیں') || text.contains('کریں')) {
      return true;
    }
    return null;
  }
}
