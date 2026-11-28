import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  var firebaseOk = false;
  try {
    // Succeeds only when google-services.json is configured (see README).
    await Firebase.initializeApp().timeout(const Duration(seconds: 6));
    firebaseOk = true;
  } catch (_) {
    firebaseOk = false; // Demo Mode only
  }
  runApp(AwaazPayApp(deps: AppDependencies.create(prefs, firebaseAvailable: firebaseOk)));
}
