import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService {
  late final stt.SpeechToText _s = stt.SpeechToText();
  bool _inited = false;
  List<stt.LocaleName> _locales = [];
  void Function(String status)? onStatus;
  void Function(String error)? onError;

  Future<bool> init() async {
    final perm = await Permission.microphone.request();
    if (!perm.isGranted) return false;
    if (_inited) return true;
    try {
      _inited = await _s.initialize(
        onStatus: (s) => onStatus?.call(s),
        onError: (e) => onError?.call(e.errorMsg),
      );
      if (_inited) _locales = await _s.locales();
    } catch (_) {
      _inited = false;
    }
    return _inited;
  }

  String? _localeFor(String lang) {
    final prefix = lang == 'ur' ? 'ur' : 'en';
    final matches = _locales.where((l) => l.localeId.replaceAll('-', '_').toLowerCase().startsWith(prefix)).toList();
    if (matches.isEmpty) return null;
    if (prefix == 'en') {
      final us = matches.where((l) => l.localeId.replaceAll('-', '_').toLowerCase() == 'en_us');
      if (us.isNotEmpty) return us.first.localeId;
    }
    return matches.first.localeId;
  }

  /// Returns false if the requested language has no installed recogniser.
  Future<bool> listen({required String lang, required void Function(String text, bool isFinal) onResult}) async {
    final id = _localeFor(lang);
    await _s.listen(
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
      localeId: id,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      listenOptions: stt.SpeechListenOptions(partialResults: true, cancelOnError: true),
    );
    return lang != 'ur' || id != null;
  }

  Future<void> stop() async {
    try {
      await _s.stop();
    } catch (_) {}
  }
}
