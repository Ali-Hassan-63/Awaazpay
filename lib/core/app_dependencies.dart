import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/data_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/voice_provider.dart';
import '../repositories/demo_repository.dart';
import '../repositories/firebase_repository.dart';
import 'services/authentication_service.dart';
import 'services/gemini_service.dart';
import 'services/intent_processing_service.dart';
import 'services/repo_manager.dart';
import 'services/speech_service.dart';
import 'services/transaction_service.dart';
import 'services/tts_service.dart';

/// Manual dependency wiring (keeps main.dart tiny and tests easy).
class AppDependencies {
  final SettingsProvider settings;
  final RepoManager repos;
  final AuthProvider auth;
  final DataProvider data;
  final VoiceProvider voice;
  AppDependencies(this.settings, this.repos, this.auth, this.data, this.voice);

  factory AppDependencies.create(SharedPreferences prefs, {required bool firebaseAvailable}) {
    final settings = SettingsProvider(prefs);
    final repos = RepoManager(
      prefs,
      demo: DemoRepository(prefs),
      firebase: firebaseAvailable ? FirebaseRepository() : null,
    );
    final auth = AuthProvider(AuthenticationService(repos, prefs), prefs, settings);
    final data = DataProvider(repos, TransactionService(repos));
    auth.addListener(() => data.syncUser(auth.user));
    final voice = VoiceProvider(
      speech: SpeechService(),
      tts: TtsService(),
      intents: IntentProcessingService(GeminiService(settings)),
      settings: settings,
      data: data,
      auth: auth,
    );
    auth.addListener(() {
      if (auth.user == null) voice.clearConversation();
    });
    return AppDependencies(settings, repos, auth, data, voice);
  }
}
