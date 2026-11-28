import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import 'app_strings.dart';

class LocalizationService {
  static String t(String key, String lang, [Map<String, String>? params]) {
    var s = (lang == 'ur' ? AppStrings.ur[key] : null) ?? AppStrings.en[key] ?? key;
    params?.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }
}

extension L10nX on BuildContext {
  /// Reactive translation (use inside build()).
  String tr(String key, [Map<String, String>? params]) =>
      LocalizationService.t(key, watch<SettingsProvider>().language, params);

  /// Non-reactive translation (use inside callbacks).
  String trr(String key, [Map<String, String>? params]) =>
      LocalizationService.t(key, read<SettingsProvider>().language, params);
}
