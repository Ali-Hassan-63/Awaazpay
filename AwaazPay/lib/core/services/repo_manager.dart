import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../repositories/data_repository.dart';
import '../../repositories/demo_repository.dart';
import '../../repositories/firebase_repository.dart';

/// Switches between the Demo and Firebase repositories at run time.
class RepoManager extends ChangeNotifier {
  RepoManager(this.prefs, {required this.demo, this.firebase});
  final SharedPreferences prefs;
  final DemoRepository demo;
  final FirebaseRepository? firebase;
  bool _useFirebase = false;

  bool get firebaseAvailable => firebase != null;
  bool get isDemo => !(_useFirebase && firebase != null);
  DataRepository get current => (_useFirebase && firebase != null) ? firebase! : demo;

  void use({required bool firebase}) {
    _useFirebase = firebase && this.firebase != null;
    notifyListeners();
  }
}
