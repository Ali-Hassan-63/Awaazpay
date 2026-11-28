import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../core/localization/localization_service.dart';
import '../core/services/bill_service.dart';
import '../core/services/intent_processing_service.dart';
import '../core/services/rule_based_intent_parser.dart';
import '../core/services/speech_service.dart';
import '../core/services/tts_service.dart';
import '../core/utils/exceptions.dart';
import '../core/utils/formatters.dart';
import '../core/utils/number_parser.dart';
import '../core/utils/validators.dart';
import '../models/chat_message.dart';
import '../models/recipient.dart';
import '../models/transaction_model.dart';
import '../models/voice_intent.dart';
import 'auth_provider.dart';
import 'data_provider.dart';
import 'settings_provider.dart';

enum AssistantState { idle, listening, processing, awaitingInput, awaitingConfirmation, awaitingPin, responding }

extension AssistantStateX on AssistantState {
  String get labelKey => switch (this) {
        AssistantState.idle => 'va_idle',
        AssistantState.listening => 'va_listening',
        AssistantState.processing => 'va_processing',
        AssistantState.awaitingInput => 'va_waiting_input',
        AssistantState.awaitingConfirmation => 'va_waiting_confirm',
        AssistantState.awaitingPin => 'va_waiting_pin',
        AssistantState.responding => 'va_responding',
      };
}

class PendingAction {
  final TransactionRequest request;
  final String summary;
  PendingAction(this.request, this.summary);
}

class _Partial {
  final VoiceIntent intent;
  final String awaiting; // amount | recipient | bill
  _Partial(this.intent, this.awaiting);
}

/// Conversation state machine:
/// listen -> recognise -> intent (Gemini/rules) -> validate -> follow-ups ->
/// summary -> confirm -> PIN -> TransactionService -> spoken result.
class VoiceProvider extends ChangeNotifier {
  VoiceProvider({
    required this.speech,
    required this.tts,
    required this.intents,
    required this.settings,
    required this.data,
    required this.auth,
  }) {
    speech.onStatus = _onStatus;
  }

  final SpeechService speech;
  final TtsService tts;
  final IntentProcessingService intents;
  final SettingsProvider settings;
  final DataProvider data;
  final AuthProvider auth;

  AssistantState state = AssistantState.idle;
  final List<ChatMessage> messages = [];
  String liveTranscript = '';
  PendingAction? pending;
  _Partial? _partial;
  bool _awaitingPin = false;
  bool _greeted = false;
  String _lang = 'en';

  String _tr(String key, [Map<String, String>? p]) => LocalizationService.t(key, _lang, p);

  void _setState(AssistantState s) {
    state = s;
    notifyListeners();
  }

  AssistantState _waitingState() {
    if (pending != null) return _awaitingPin ? AssistantState.awaitingPin : AssistantState.awaitingConfirmation;
    if (_partial != null) return AssistantState.awaitingInput;
    return AssistantState.idle;
  }

  void ensureGreeting() {
    if (_greeted) return;
    _greeted = true;
    _lang = settings.language;
    messages.add(ChatMessage(_tr('v_greeting'), false));
    notifyListeners();
  }

  void clearConversation() {
    _clearFlow();
    messages.clear();
    _greeted = false;
    tts.stop();
    state = AssistantState.idle;
    ensureGreeting();
  }

  void _clearFlow() {
    pending = null;
    _partial = null;
    _awaitingPin = false;
  }

  // ---- listening ---------------------------------------------------------
  Future<void> toggleListening() async {
    if (state == AssistantState.listening) {
      await speech.stop();
      if (liveTranscript.trim().isNotEmpty) {
        _onFinal(liveTranscript);
      } else {
        _setState(_waitingState());
      }
    } else {
      await startListening();
    }
  }

  Future<void> startListening() async {
    if (state == AssistantState.listening || state == AssistantState.processing) return;
    await tts.stop();
    _lang = settings.language;
    final ok = await speech.init();
    if (!ok) {
      messages.add(ChatMessage(_tr('v_no_mic'), false));
      _setState(_waitingState());
      return;
    }
    liveTranscript = '';
    _setState(AssistantState.listening);
    try {
      final localeOk = await speech.listen(
        lang: settings.language,
        onResult: (text, isFinal) {
          liveTranscript = text;
          notifyListeners();
          if (isFinal) _onFinal(text);
        },
      );
      if (!localeOk) {
        messages.add(ChatMessage(_tr('v_ur_unavailable'), false));
        notifyListeners();
      }
    } catch (_) {
      messages.add(ChatMessage(_tr('v_no_mic'), false));
      _setState(_waitingState());
    }
  }

  void _onStatus(String s) {
    if ((s == 'done' || s == 'notListening') && state == AssistantState.listening) {
      if (liveTranscript.trim().isNotEmpty) {
        _onFinal(liveTranscript);
      } else {
        _setState(_waitingState());
      }
    }
  }

  void _onFinal(String text) {
    if (state != AssistantState.listening) return;
    speech.stop();
    if (text.trim().isEmpty) {
      _setState(_waitingState());
      return;
    }
    handleUtterance(text);
  }

  // ---- understanding -----------------------------------------------------
  String _detectLang(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text) ? 'ur' : 'en';

  Future<void> handleUtterance(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    ensureGreeting();
    _lang = _detectLang(clean) == 'ur' ? 'ur' : (RegExp(r'[A-Za-z]').hasMatch(clean) ? 'en' : settings.language);
    messages.add(ChatMessage(clean, true));
    liveTranscript = '';
    _setState(AssistantState.processing);
    try {
      if (_awaitingPin) {
        if (RuleBasedIntentParser.isCancel(clean) || ConfirmationParser.parse(clean) == false) return cancelAll();
        return _say(_tr('v_use_pin_box'));
      }
      final names = data.recipients.map((r) => r.name).toList();
      if (pending != null) {
        final c = ConfirmationParser.parse(clean);
        if (c == true) return confirmPending();
        if (c == false) return cancelAll();
        if (RuleBasedIntentParser.parse(clean, recipientNames: names).intent == Intents.unknown) {
          return _say(_tr('v_again_confirm'), listenAfter: true);
        }
      }
      if (_partial != null) {
        if (RuleBasedIntentParser.isCancel(clean)) return cancelAll();
        final merged = _fillSlot(clean, names);
        if (merged != null) return _dispatch(merged);
      }
      final intent = await intents.process(clean, lang: _lang, recipientNames: names);
      await _dispatch(intent);
    } catch (_) {
      await _say(_tr('v_unknown'));
    }
  }

  VoiceIntent? _fillSlot(String clean, List<String> names) {
    final p = _partial!;
    switch (p.awaiting) {
      case 'amount':
        final a = NumberParser.extractAmount(clean);
        return a == null ? null : p.intent.copyWith(amount: a.toDouble());
      case 'recipient':
        final r = RuleBasedIntentParser.extractRecipient(clean, names) ?? _plainName(clean);
        return r == null ? null : p.intent.copyWith(recipient: r);
      case 'bill':
        final c = RuleBasedIntentParser.detectBillCategory(clean);
        return c == null ? null : p.intent.copyWith(billCategory: c);
    }
    return null;
  }

  String? _plainName(String s) {
    final t = s.trim();
    if (t.isEmpty || t.length > 30 || RegExp(r'\d').hasMatch(t)) return null;
    return t.split(' ').first;
  }

  Recipient? _matchRecipient(String? raw) {
    if (raw == null) return null;
    final n = raw.trim().toLowerCase();
    for (final r in data.recipients) {
      if (r.name.toLowerCase() == n) return r;
    }
    final found = RuleBasedIntentParser.extractRecipient(raw, data.recipients.map((r) => r.name).toList());
    if (found != null) {
      for (final r in data.recipients) {
        if (r.name.toLowerCase() == found.toLowerCase()) return r;
      }
    }
    return null;
  }

  // ---- dispatch ----------------------------------------------------------
  Future<void> _dispatch(VoiceIntent i) async {
    if (i.intent == Intents.unknown) {
      if (_partial != null) return _reAsk();
      return _say(_tr('v_unknown'));
    }
    if (i.intent != Intents.cancelTransaction) _clearFlow();
    switch (i.intent) {
      case Intents.checkBalance:
        return _say(_tr('v_balance', {'amt': Fmt.spoken(data.balance, _lang)}));
      case Intents.transactionHistory:
        return _history();
      case Intents.sendMoney:
        return _send(i);
      case Intents.payBill:
        return _bill(i);
      case Intents.mobileRecharge:
        return _recharge(i);
      case Intents.findRecipient:
        final r = _matchRecipient(i.recipient);
        if (r == null) return _say(_tr('v_recipient_not_found', {'name': i.recipient ?? ''}));
        return _say(_tr('v_find_result', {'name': r.name, 'phone': r.phone}));
      case Intents.changeLanguage:
        final target = i.targetLanguage ?? (settings.language == 'en' ? 'ur' : 'en');
        settings.setLanguage(target);
        _lang = target;
        return _say(_tr('v_lang_changed'));
      case Intents.cancelTransaction:
        return cancelAll();
      case Intents.help:
        return _say(_tr('v_help'));
    }
    return _say(_tr('v_unknown'));
  }

  Future<void> _reAsk() {
    final p = _partial!;
    final key = switch (p.awaiting) {
      'amount' => 'v_ask_amount',
      'recipient' => 'v_ask_recipient',
      _ => 'v_ask_bill',
    };
    return _say(_tr(key, {'name': p.intent.recipient ?? ''}), listenAfter: true);
  }

  Future<void> _history() {
    final list = data.transactions.take(3).toList();
    if (list.isEmpty) return _say(_tr('v_history_none'));
    final lines = list.map((t) => _tr('v_history_item', {
          'type': _tr(t.type.labelKey),
          'amt': Fmt.spoken(t.amount, _lang),
          'name': t.recipientName,
          'date': Fmt.date(t.timestamp),
          'status': _tr(t.status.labelKey),
        }));
    return _say('${_tr('v_history_intro')} ${lines.join(' ')}',
        actionLabel: _tr('view_all'), actionRoute: '/transactions');
  }

  Future<void> _send(VoiceIntent i) async {
    if (i.recipient == null && i.phone == null) {
      _partial = _Partial(i, 'recipient');
      return _say(_tr('v_ask_recipient'), listenAfter: true);
    }
    final r = _matchRecipient(i.recipient);
    final String name;
    final String? phone;
    if (r != null) {
      name = r.name;
      phone = r.phone;
    } else if (i.phone != null) {
      name = i.phone!;
      phone = i.phone;
    } else {
      return _say(_tr('v_recipient_not_found', {'name': i.recipient ?? ''}));
    }
    if (i.amount == null) {
      _partial = _Partial(i.copyWith(recipient: name), 'amount');
      return _say(_tr('v_ask_amount', {'name': name}), listenAfter: true);
    }
    if (Validators.amount(i.amount.toString()) != null) return _say(_tr('v_exceeds_limit'));
    final req = TransactionRequest(type: TxType.sendMoney, amount: i.amount!, recipientName: name, recipientPhone: phone);
    return _askConfirm(req, _tr('v_confirm_send', {'amt': Fmt.spoken(i.amount!, _lang), 'name': name}));
  }

  Future<void> _bill(VoiceIntent i) async {
    final cat = i.billCategory;
    if (cat == null) {
      _partial = _Partial(i, 'bill');
      return _say(_tr('v_ask_bill'), listenAfter: true);
    }
    final bill = BillService.linked(cat);
    if (bill == null) return _say(_tr('v_no_bill'));
    final req = TransactionRequest(
      type: TxType.billPayment,
      amount: bill.amount,
      recipientName: bill.biller,
      meta: {'category': cat, 'reference': bill.reference, 'customer': bill.customerName},
    );
    return _askConfirm(req, _tr('v_confirm_bill', {
      'cat': _tr('cat_$cat'), 'amt': Fmt.spoken(bill.amount, _lang), 'biller': bill.biller,
    }));
  }

  Future<void> _recharge(VoiceIntent i) async {
    final phone = PhoneUtils.normalize(i.phone ?? auth.user?.phone ?? '');
    if (!PhoneUtils.isValid(phone)) return _say(_tr('v_bad_phone'));
    if (i.amount == null) {
      _partial = _Partial(i.copyWith(phone: phone), 'amount');
      return _say(_tr('v_ask_amount_recharge'), listenAfter: true);
    }
    if (Validators.amount(i.amount.toString()) != null) return _say(_tr('v_exceeds_limit'));
    final net = i.network ?? PhoneUtils.networkOf(phone) ?? 'jazz';
    final req = TransactionRequest(
      type: TxType.mobileRecharge,
      amount: i.amount!,
      recipientName: phone,
      recipientPhone: phone,
      meta: {'network': net},
    );
    return _askConfirm(req, _tr('v_confirm_recharge', {
      'phone': phone, 'network': _tr('net_$net'), 'amt': Fmt.spoken(i.amount!, _lang),
    }));
  }

  Future<void> _askConfirm(TransactionRequest req, String summary) {
    pending = PendingAction(req, summary);
    _partial = null;
    _awaitingPin = false;
    return _say(summary, listenAfter: true);
  }

  // ---- confirmation / PIN ------------------------------------------------
  Future<void> confirmPending() async {
    if (pending == null) return;
    _awaitingPin = true;
    await _say(_tr('v_enter_pin'));
  }

  Future<void> rejectPending() => cancelAll();

  Future<void> cancelAll() async {
    final had = pending != null || _partial != null;
    _clearFlow();
    await tts.stop();
    await _say(_tr(had ? 'v_cancelled' : 'v_nothing_cancel'));
  }

  /// Called by the on-screen PIN box. Wrong PIN rethrows so the box can show it.
  Future<void> submitPin(String pin) async {
    final p = pending;
    if (p == null) return;
    try {
      final tx = await data.executeTransaction(p.request, pin);
      _clearFlow();
      final key = switch (tx.type) {
        TxType.sendMoney => 'v_success_send',
        TxType.billPayment => 'v_success_bill',
        TxType.mobileRecharge => 'v_success_recharge',
      };
      unawaited(_say(
        _tr(key, {'amt': Fmt.spoken(tx.amount, _lang), 'name': tx.recipientName, 'ref': tx.reference}),
        actionLabel: _tr('open_receipt'),
        actionRoute: '/transaction/${tx.id}',
      ));
    } on AppException catch (e) {
      if (e.key == 'err_wrong_pin' || e.key == 'err_pin_locked') rethrow;
      _clearFlow();
      final key = e.key == 'err_insufficient' ? 'v_insufficient' : 'v_failed';
      unawaited(_say(_tr(key, {'bal': e.params['balance'] ?? Fmt.pkr(data.balance)})));
    }
  }

  // ---- speaking ----------------------------------------------------------
  Future<void> _say(String text, {bool listenAfter = false, String? actionLabel, String? actionRoute}) async {
    messages.add(ChatMessage(text, false, actionLabel: actionLabel, actionRoute: actionRoute));
    _setState(AssistantState.responding);
    if (settings.speakResponses) {
      await tts.speak(text, _lang, rate: settings.speechRate);
    }
    if (state == AssistantState.responding) {
      final next = _waitingState();
      _setState(next);
      if (listenAfter && settings.autoListen && next != AssistantState.idle && next != AssistantState.awaitingPin) {
        await startListening();
      }
    }
  }
}
