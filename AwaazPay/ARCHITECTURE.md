# AwaazPay - Architecture

## Layers

- **UI (`features/`, `shared/widgets/`)** - screens and reusable components (AppButton, AppTextField, AppCard, MicButton, PinEntry, PaymentFlow, TxTile...).
- **State (`providers/`)** - `SettingsProvider` (language, accessibility, voice prefs), `AuthProvider`, `DataProvider` (balance, history, recipients), `VoiceProvider` (assistant state machine). Plain `ChangeNotifier` + `provider`.
- **Services (`core/services/`)** - SpeechService, TtsService, GeminiService, RuleBasedIntentParser, IntentProcessingService, TransactionService, WalletService, AuthenticationService, BillService, RepoManager. `LocalizationService` lives in `core/localization/`.
- **Repositories (`repositories/`)** - `DataRepository` interface; `DemoRepository` and `FirebaseRepository`. `RepoManager` selects one at run time (Firebase only if initialised and chosen; Demo otherwise).
- **Models (`models/`)** - AppUser, Recipient, TransactionModel / TransactionRequest, BillInfo, VoiceIntent (+ IntentValidator), ChatMessage, AppNotification.

## Voice pipeline

1. Mic button -> `SpeechService` (permission, locale `en_US` / `ur_PK` if installed) -> recognised text (or typed text).
2. `IntentProcessingService`: if a Gemini key exists, `GeminiService` returns JSON; `IntentValidator` whitelists intent, clamps amount (0, 1,000,000], sanitises name, bill category, network, phone, and forces `requiresConfirmation` for financial intents. Anything invalid or any error -> `RuleBasedIntentParser`. Rule results also fill gaps in validated AI output; they never override it.
3. `VoiceProvider` resolves recipient from saved recipients, asks follow-ups for missing amount / recipient / bill type, builds a `TransactionRequest`, speaks a summary, and waits for yes/no (voice or buttons).
4. On "yes" the PIN box appears. **PINs are typed, never spoken.**
5. `DataProvider.executeTransaction` -> `TransactionService.execute`: re-validates the request, verifies the PIN (3 failures -> 30 s lock), then the repository performs an atomic, idempotent debit.
6. Result is added to history and spoken in the language the user spoke.

Replies are produced in the language of the utterance (Arabic-script text -> Urdu, otherwise English), independent of the UI language.

## Security principles

Gemini never executes anything; AI output is untrusted and validated; recognised speech alone never moves money (explicit confirmation + PIN); no plaintext PIN; Firestore rules isolate users and make the ledger immutable; idempotency keys prevent duplicates; all UI labels state that payments are simulated.

## Navigation

GoRouter with an auth/onboarding redirect and a `StatefulShellRoute` (bottom navigation: Home, Transactions, Voice, Payments, Profile). Flows (send, bills, recharge, receipt, settings...) are pushed full-screen routes.

## Localization and accessibility

Map-based `AppStrings` (en/ur, fallback to English), `Locale` + Material localisation delegates (RTL automatic for `ur`), text scale 1.0/1.25/1.5 applied through `MediaQuery`, high-contrast theme, large 56 px buttons, semantic labels/tooltips on icon buttons and the mic, live-region status pill, spoken responses.
