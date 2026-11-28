import '../../models/voice_intent.dart';
import 'gemini_service.dart';
import 'rule_based_intent_parser.dart';

class IntentProcessingService {
  IntentProcessingService(this.gemini);
  final GeminiService gemini;

  Future<VoiceIntent> process(String text, {required String lang, List<String> recipientNames = const []}) async {
    final rules = RuleBasedIntentParser.parse(text, recipientNames: recipientNames);
    if (gemini.isConfigured) {
      final json = await gemini.interpret(text, lang);
      if (json != null) {
        final v = IntentValidator.validate(json, raw: text, source: 'gemini');
        if (v != null && v.intent != Intents.unknown) {
          // Only fill gaps from the rule parser; never override validated AI fields.
          return v.copyWith(
            recipient: v.recipient ?? rules.recipient,
            amount: v.amount ?? rules.amount,
            billCategory: v.billCategory ?? rules.billCategory,
            network: v.network ?? rules.network,
            phone: v.phone ?? rules.phone,
          );
        }
      }
    }
    return rules;
  }
}
