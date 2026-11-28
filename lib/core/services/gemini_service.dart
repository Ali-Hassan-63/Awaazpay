import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../providers/settings_provider.dart';

/// Gemini is used ONLY to turn text into structured JSON. It never executes
/// anything; output goes through IntentValidator and TransactionService.
class GeminiService {
  GeminiService(this.settings, {http.Client? client}) : _client = client ?? http.Client();
  final SettingsProvider settings;
  final http.Client _client;

  static const _envKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _model = String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-2.5-flash');

  String get apiKey => settings.geminiKey.isNotEmpty ? settings.geminiKey : _envKey;
  bool get isConfigured => apiKey.trim().isNotEmpty;

  static const _system = '''
You are the intent parser of AwaazPay, a Pakistani voice payment app. The user speaks English or Urdu.
Return ONLY a JSON object, no prose, with these keys:
{"intent": one of [check_balance, send_money, pay_bill, mobile_recharge, transaction_history, find_recipient, change_language, cancel_transaction, help, unknown],
 "recipient": string or null (person's name, in Latin script if you can, e.g. "Ahmed"),
 "amount": number or null (rupees, digits only; convert Urdu words, e.g. "پانچ سو" = 500),
 "currency": "PKR",
 "language": "en" or "ur" (language the user spoke),
 "target_language": "en" or "ur" or null (only for change_language),
 "bill_category": one of [electricity, gas, water, internet] or null,
 "network": one of [jazz, zong, ufone, telenor] or null,
 "phone": 11-digit Pakistani mobile number starting 03 or null,
 "requires_confirmation": true for send_money, pay_bill, mobile_recharge, else false}
Never invent values the user did not say. Use null when missing. If unsure use intent "unknown".''';

  Future<Map<String, dynamic>?> interpret(String text, String lang) async {
    if (!isConfigured) return null;
    try {
      final uri = Uri.https('generativelanguage.googleapis.com', '/v1beta/models/$_model:generateContent');
      final res = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
            body: jsonEncode({
              'systemInstruction': {'parts': [{'text': _system}]},
              'contents': [{'role': 'user', 'parts': [{'text': text}]}],
              'generationConfig': {'temperature': 0, 'responseMimeType': 'application/json'},
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      var out = body['candidates'][0]['content']['parts'][0]['text'] as String;
      out = out.replaceAll(RegExp(r'^```(?:json)?|```$', multiLine: true), '').trim();
      final parsed = jsonDecode(out);
      return parsed is Map<String, dynamic> ? parsed : null;
    } catch (_) {
      return null; // network/quota/parse error -> caller falls back to rules
    }
  }
}
