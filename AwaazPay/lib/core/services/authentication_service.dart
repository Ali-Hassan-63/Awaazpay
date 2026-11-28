import 'package:shared_preferences/shared_preferences.dart';
import '../../models/app_user.dart';
import 'repo_manager.dart';

class AuthenticationService {
  AuthenticationService(this._repos, this._prefs);
  final RepoManager _repos;
  final SharedPreferences _prefs;
  static const _modeKey = 'session_mode';

  bool get isDemo => _repos.isDemo;
  bool get firebaseAvailable => _repos.firebaseAvailable;

  Future<AppUser?> restore() async {
    final mode = _prefs.getString(_modeKey);
    if (mode == 'firebase' && _repos.firebaseAvailable) {
      _repos.use(firebase: true);
      return _repos.current.currentUser();
    }
    if (mode == 'demo') {
      _repos.use(firebase: false);
      return _repos.current.currentUser();
    }
    return null;
  }

  Future<AppUser> login(String email, String password) async {
    final fb = _repos.firebaseAvailable;
    _repos.use(firebase: fb);
    final u = await _repos.current.login(email, password);
    await _prefs.setString(_modeKey, fb ? 'firebase' : 'demo');
    return u;
  }

  Future<AppUser> loginDemo() async {
    _repos.use(firebase: false);
    final u = await _repos.demo.loginDemo();
    await _prefs.setString(_modeKey, 'demo');
    return u;
  }

  Future<AppUser> register({
    required String name, required String email, required String phone,
    required String password, required String language, required String pinHash,
  }) async {
    final fb = _repos.firebaseAvailable;
    _repos.use(firebase: fb);
    final u = await _repos.current.register(
      name: name, email: email, phone: phone, password: password, language: language, pinHash: pinHash,
    );
    await _prefs.setString(_modeKey, fb ? 'firebase' : 'demo');
    return u;
  }

  Future<void> logout() async {
    await _repos.current.logout();
    await _prefs.remove(_modeKey);
  }

  Future<void> resetPassword(String email) => _repos.current.resetPassword(email);
  Future<AppUser> updateProfile(AppUser u) => _repos.current.updateProfile(u);
  Future<void> changePassword(String current, String next) =>
      _repos.current.changePassword(current: current, next: next);
}
