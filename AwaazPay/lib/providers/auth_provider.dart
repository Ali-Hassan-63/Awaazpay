import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/authentication_service.dart';
import '../core/utils/exceptions.dart';
import '../core/utils/secret_hasher.dart';
import '../models/app_user.dart';
import 'settings_provider.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._svc, this._prefs, this._settings);
  final AuthenticationService _svc;
  final SharedPreferences _prefs;
  final SettingsProvider _settings;

  AppUser? user;
  bool initialized = false;
  bool loading = false;
  String? errorKey;
  String? photoPath;

  bool get isLoggedIn => user != null;
  bool get isDemo => _svc.isDemo;
  bool get firebaseAvailable => _svc.firebaseAvailable;

  Future<void> init() async {
    photoPath = _prefs.getString('profile_photo');
    try {
      user = await _svc.restore();
      if (user != null) _settings.setLanguage(user!.language);
    } catch (_) {
      user = null;
    }
    initialized = true;
    notifyListeners();
  }

  Future<bool> _run(Future<AppUser?> Function() f) async {
    loading = true;
    errorKey = null;
    notifyListeners();
    try {
      final u = await f();
      user = u;
      if (u != null) _settings.setLanguage(u.language);
      return true;
    } on AppException catch (e) {
      errorKey = e.key;
      return false;
    } catch (_) {
      errorKey = 'err_generic';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) => _run(() => _svc.login(email, password));
  Future<bool> loginDemo() => _run(() => _svc.loginDemo());

  Future<bool> register({
    required String name, required String email, required String phone,
    required String password, required String pin,
  }) =>
      _run(() => _svc.register(
            name: name, email: email, phone: phone, password: password,
            language: _settings.language, pinHash: SecretHasher.hash(pin),
          ));

  Future<void> logout() async {
    try {
      await _svc.logout();
    } catch (_) {}
    user = null;
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    loading = true; errorKey = null; notifyListeners();
    try {
      await _svc.resetPassword(email);
      return true;
    } on AppException catch (e) {
      errorKey = e.key;
      return false;
    } catch (_) {
      errorKey = 'err_generic';
      return false;
    } finally {
      loading = false; notifyListeners();
    }
  }

  Future<bool> updateProfile({required String name, required String phone, required String language}) =>
      _run(() => _svc.updateProfile(user!.copyWith(name: name, phone: phone, language: language)));

  Future<bool> changePassword(String current, String next) async {
    loading = true; errorKey = null; notifyListeners();
    try {
      await _svc.changePassword(current, next);
      return true;
    } on AppException catch (e) {
      errorKey = e.key;
      return false;
    } catch (_) {
      errorKey = 'err_generic';
      return false;
    } finally {
      loading = false; notifyListeners();
    }
  }

  /// Profile image is stored on-device only (no cloud storage in this build).
  Future<void> setPhotoPath(String path) async {
    photoPath = path;
    await _prefs.setString('profile_photo', path);
    notifyListeners();
  }
}
