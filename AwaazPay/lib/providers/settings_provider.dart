import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/localization/localization_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._prefs) {
    language = _prefs.getString('language') ?? 'en';
    textScale = _prefs.getDouble('textScale') ?? 1.0;
    highContrast = _prefs.getBool('highContrast') ?? false;
    speakResponses = _prefs.getBool('speakResponses') ?? true;
    autoListen = _prefs.getBool('autoListen') ?? true;
    speechRate = _prefs.getDouble('speechRate') ?? 0.5;
    notifyPayments = _prefs.getBool('notifyPayments') ?? true;
    notifyPromos = _prefs.getBool('notifyPromos') ?? false;
    onboardingDone = _prefs.getBool('onboardingDone') ?? false;
    geminiKey = _prefs.getString('geminiKey') ?? '';
  }
  final SharedPreferences _prefs;

  late String language;
  late double textScale;
  late bool highContrast, speakResponses, autoListen, notifyPayments, notifyPromos, onboardingDone;
  late double speechRate;
  late String geminiKey;

  bool get isRtl => language == 'ur';
  String t(String key, [Map<String, String>? params]) => LocalizationService.t(key, language, params);

  void setLanguage(String v) {
    if (v == language) return;
    language = v;
    _prefs.setString('language', v);
    notifyListeners();
  }

  void setTextScale(double v) { textScale = v; _prefs.setDouble('textScale', v); notifyListeners(); }
  void setHighContrast(bool v) { highContrast = v; _prefs.setBool('highContrast', v); notifyListeners(); }
  void setSpeakResponses(bool v) { speakResponses = v; _prefs.setBool('speakResponses', v); notifyListeners(); }
  void setAutoListen(bool v) { autoListen = v; _prefs.setBool('autoListen', v); notifyListeners(); }
  void setSpeechRate(double v) { speechRate = v; _prefs.setDouble('speechRate', v); notifyListeners(); }
  void setNotifyPayments(bool v) { notifyPayments = v; _prefs.setBool('notifyPayments', v); notifyListeners(); }
  void setNotifyPromos(bool v) { notifyPromos = v; _prefs.setBool('notifyPromos', v); notifyListeners(); }
  void setOnboardingDone() { onboardingDone = true; _prefs.setBool('onboardingDone', true); notifyListeners(); }
  void setGeminiKey(String v) { geminiKey = v.trim(); _prefs.setString('geminiKey', geminiKey); notifyListeners(); }
}
