import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';

/// Validators return a localization key (or null when valid).
class Validators {
  static String? required(String? v) => (v == null || v.trim().isEmpty) ? 'val_required' : null;

  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'val_required';
    if (v.trim().length < 3) return 'val_name_short';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'val_required';
    final ok = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(v.trim());
    return ok ? null : 'val_email_invalid';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'val_required';
    if (v.length < 8) return 'val_password_short';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'val_password_weak';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'val_required';
    return PhoneUtils.isValid(PhoneUtils.normalize(v)) ? null : 'val_phone_invalid';
  }

  static String? amount(String? v, {double max = 50000}) {
    final a = double.tryParse((v ?? '').replaceAll(',', '').trim());
    if (a == null || a <= 0 || a.isNaN || a.isInfinite) return 'val_amount_invalid';
    if (a > max) return 'val_amount_max';
    return null;
  }

  static String? pin(String? v) => RegExp(r'^\d{4}$').hasMatch(v ?? '') ? null : 'val_pin_invalid';

  static String? matches(String? v, String other) => v == other ? null : 'val_mismatch';

  /// Translate a validator key for display inside a FormField.
  static String? tr(BuildContext context, String? key) =>
      key == null ? null : context.read<SettingsProvider>().t(key);
}

class PhoneUtils {
  static String normalize(String s) {
    var d = s.replaceAll(RegExp(r'[^\d+]'), '');
    if (d.startsWith('+92')) {
      d = '0${d.substring(3)}';
    } else if (d.startsWith('0092')) {
      d = '0${d.substring(4)}';
    } else if (d.startsWith('92') && d.length == 12) {
      d = '0${d.substring(2)}';
    }
    return d;
  }

  static bool isValid(String normalized) => RegExp(r'^03\d{9}$').hasMatch(normalized);

  /// Returns jazz | zong | ufone | telenor, or null.
  static String? networkOf(String phone) {
    final p = normalize(phone);
    if (!isValid(p)) return null;
    final prefix = int.parse(p.substring(1, 4));
    if ((prefix >= 300 && prefix <= 309) || (prefix >= 320 && prefix <= 329)) return 'jazz';
    if (prefix >= 310 && prefix <= 319) return 'zong';
    if (prefix >= 330 && prefix <= 339) return 'ufone';
    if (prefix >= 340 && prefix <= 349) return 'telenor';
    return null;
  }
}
