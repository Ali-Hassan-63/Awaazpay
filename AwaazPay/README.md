# AwaazPay

**AI-powered, voice-first digital payment assistant** (Flutter, Android) for people who find banking apps hard to use: elderly users, first-time digital users and Urdu speakers. Say *"Send 500 rupees to Ahmed"* or *"احمد کو پانچ سو روپے بھیج دو"* and AwaazPay walks you through a safe, confirmed payment.

> **All money in this project is simulated.** No bank or real payment network is connected. This is a university-level demonstration project.

## 1. Features

- Animated splash, 3-screen onboarding, English/Urdu selection (full RTL support)
- Registration, login, logout, forgot password, session persistence, profile (with local profile photo)
- Dashboard: greeting, wallet balance with hide/show, Send / Bills / Recharge shortcuts, recent recipients, recent transactions, notifications, big animated mic button
- **Voice assistant** (English + Urdu): listening / processing / waiting-for-answer / waiting-for-confirmation / PIN / responding states, follow-up questions for missing details, spoken summary, explicit confirmation, on-screen PIN, spoken result
- Send money (search/add recipients, review, PIN, receipt), bill payment (electricity, gas, water, internet; simulated biller directory), mobile recharge (Jazz, Zong, Ufone, Telenor)
- Transaction history: search, filter by type / status / date, details and receipt
- Settings: language, text size (normal / large / extra large), high contrast, voice preferences (spoken replies, speed, auto-listen), notifications, Gemini key, change password, change PIN, help, about, reset demo data
- **Demo Mode**: everything works with no Firebase and no Gemini key
- Firebase Auth + Firestore backend (optional), security rules, indexes

## 2. Technology stack

Flutter / Dart, Material 3, Google Fonts, Provider (state), GoRouter (navigation), speech_to_text, flutter_tts, permission_handler, SharedPreferences, Firebase Auth, Cloud Firestore, Google Gemini REST API, image_picker, crypto.

## 3. Architecture (summary - see ARCHITECTURE.md)

```
Voice -> SpeechService -> text -> IntentProcessingService (Gemini, else rule-based)
      -> IntentValidator -> VoiceProvider (follow-ups, summary) -> user confirmation
      -> PIN -> TransactionService (re-validate, verify PIN) -> DataRepository (Demo | Firebase, atomic + idempotent)
      -> TextToSpeechService
```
Gemini only converts words to JSON. It never executes anything.

## 4. Prerequisites (Windows 11)

1. **Flutter SDK 3.27 or newer** (Dart 3.3+): https://docs.flutter.dev/get-started/install/windows/mobile
2. **Android Studio** (for the Android SDK + emulator) and accept licences: `flutter doctor --android-licenses`
3. **VS Code** with the *Flutter* and *Dart* extensions
4. An Android phone (USB debugging on) or an emulator with a Google Play image (needed for speech recognition)

Check everything with `flutter doctor`.

## 5. Install and run (Demo Mode, no accounts needed)

1. Extract `AwaazPay_Complete_Project.zip`. You get one folder: `AwaazPay`.
2. Open that folder in VS Code (*File > Open Folder*), then open the built-in terminal (Ctrl+`).
3. **One-time setup** (generates the Gradle wrapper and launcher icons; your existing files are not overwritten):
   ```
   flutter create --platforms=android --org com.awaazpay --project-name awaazpay .
   flutter pub get
   ```
   (Or double-click `setup_windows.bat`.)
4. Start an emulator or connect your phone, then run:
   ```
   flutter run
   ```
5. On the login screen press **Try Demo Mode** (or just press **Login**: demo credentials are pre-filled).

### Demo credentials

| Item | Value |
|---|---|
| Email | `demo@awaazpay.com` |
| Password | `demo1234` |
| Transaction PIN | `1234` |
| Phone | `03001234567` |
| Name / balance | Ahmed Khan / PKR 25,000 |
| Recipients | Ali, Ahmed, Sara, Usman |

Sample bill references (simulated): electricity `11223344556677`, gas `5566778899`, water `9900112233`, internet `7788990011` (more are shown as tappable chips in the Bills screen).

### Things to try with the voice assistant

English: "Check my balance" - "Send 500 rupees to Ahmed" - "Show my recent transactions" - "Pay my electricity bill" - "Recharge my mobile with 200 rupees" - "Change language to Urdu" - "Cancel the transaction".
Urdu: "میرا بیلنس کتنا ہے؟" - "احمد کو پانچ سو روپے بھیج دو۔" - "میرا بجلی کا بل ادا کرو۔" - "میرے موبائل میں دو سو روپے کا بیلنس بھیج دو۔" - "ٹرانزیکشن منسوخ کر دو۔"

If the microphone or Urdu recogniser is unavailable (emulators often lack them), type the command in the box under the mic: the whole flow works identically. For Urdu speech, install the Urdu voice pack in Android *Settings > Google > Voice*.

**Flow example:** "Send 500 rupees to Ahmed" -> assistant says the summary -> you say "yes" (or tap *Yes, continue*) -> type PIN `1234` -> balance drops by 500 and a receipt link appears. Saying "send money to Ali" asks "How much?" first. Insufficient balance and wrong PIN show clear messages.

## 6. Gemini configuration (optional)

Without a key the app uses the built-in rule-based parser (English, Urdu, some Roman-Urdu). With a key, Gemini handles free-form phrasing; the rule parser still fills gaps and is the automatic fallback on any error/timeout.

1. Get a key at https://aistudio.google.com/apikey
2. Either enter it in the app (*Profile > Settings > AI assistant*), **or** copy `dart_defines.example.json` to `dart_defines.json`, fill it in and run:
   ```
   flutter run --dart-define-from-file=dart_defines.json
   ```
   (VS Code: use the "AwaazPay (with Gemini)" launch configuration.) `.env.example` lists the same variables.
3. Default model is `gemini-2.5-flash`; change it with `GEMINI_MODEL`.

Security note: a key inside a mobile app can be extracted. That is acceptable for a demo; in production call Gemini from a backend.

## 7. Firebase configuration (optional)

Skip this to stay in Demo Mode. To use real accounts + Firestore:

1. Create a project at https://console.firebase.google.com. Enable **Authentication > Email/Password** and create a **Firestore** database.
2. Add an Android app with package name **`com.awaazpay.app`**. Download `google-services.json` and save it as `android/app/google-services.json` (see `firebase/google-services.json.template`). The Gradle script applies the Google Services plugin automatically only when this file exists.
3. Deploy the rules and indexes (needs Firebase CLI: `npm i -g firebase-tools`):
   ```
   cd firebase
   firebase login
   firebase use --add
   firebase deploy --only firestore
   ```
4. Run the app. The login screen now says Firebase is connected. Register an account (it gets a simulated PKR 25,000 wallet and the PIN you choose). **Try Demo Mode** still works offline.

## 8. Build an APK

```
flutter build apk --release
```
Output: `build\app\outputs\flutter-apk\app-release.apk` (signed with the debug key, fine for demos).

## 9. Tests

```
flutter analyze
flutter test
```
See `TESTING.md` for what is covered and manual test checklist.

## 10. Project structure

```
AwaazPay/
  lib/
    main.dart, app.dart
    core/ {constants, theme, routing, localization, services, utils}
    models/  repositories/  providers/
    features/ {onboarding, authentication, dashboard, voice_assistant, send_money,
               bill_payment, mobile_recharge, transactions, profile, settings}
    shared/widgets/
  test/  firebase/  android/  assets/
  pubspec.yaml  README.md  DATABASE.md  ARCHITECTURE.md  TESTING.md  .env.example
```

## 11. Known limitations

- Payments are simulated; there is no bank or payment-gateway integration.
- Transactions and PIN checks run on the client (atomic Firestore transaction + rules). A production system must move debits and PIN verification to Cloud Functions / a server; the supplied rules limit the damage (balance can only decrease, ledger rows are immutable) but cannot fully replace server-side logic. Cloud Functions are not included.
- A 4-digit PIN hashed on the client can be brute-forced offline if the user document leaks; the app salts and iterates the hash and locks after 3 wrong attempts for 30 seconds.
- Speech quality depends on the phone's recogniser; Urdu needs the Urdu voice pack. Urdu text-to-speech depends on an installed Urdu TTS voice.
- The profile photo is stored on the device only (no cloud storage).
- Gemini key is stored in plain SharedPreferences / compiled into the app (demo-grade).
- Only Android is configured. The rule-based parser covers common phrasings, not all of natural Urdu.
- Notification toggles are stored as preferences; push notifications (FCM) are not implemented.

## 12. Future improvements

Cloud Functions for server-side payments and PIN checks, biometrics, FCM push notifications, real bill-aggregator/telco APIs, voice biometrics, offline queueing, QR payments, iOS support, richer Urdu NLP and on-device speech models.
