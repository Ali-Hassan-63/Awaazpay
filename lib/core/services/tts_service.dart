import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  late final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
    _ready = true;
  }

  Future<void> speak(String text, String lang, {double rate = 0.5}) async {
    try {
      await _init();
      await _tts.setLanguage(lang == 'ur' ? 'ur-PK' : 'en-US');
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(1.0);
      await _tts.speak(text).timeout(const Duration(seconds: 25));
    } catch (_) {/* TTS engine missing: app stays usable with on-screen text */}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
