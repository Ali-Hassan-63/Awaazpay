# AwaazPay - Testing

Run: `flutter analyze` then `flutter test`.

## Automated tests (`test/`)

`unit_test.dart`
- Login / registration validation (email, password, phone, name, PIN, amount, confirm)
- Network detection from phone prefix
- Amount extraction: digits, English words, Urdu words (`پانچ سو`, `ایک ہزار پانچ سو`), Urdu digits, no false positives (`بھیج دو`)
- Rule-based intents for every example English and Urdu command in the brief, recipient extraction, confirmation parser
- AI-output validation (unknown intent rejected, bad amount/recipient/phone/network dropped, confirmation forced)
- Wallet: seed data, successful transfer, wrong PIN, PIN lockout, insufficient balance, duplicate protection (same idempotency key), request validation, bill payment, mobile recharge, reset demo data
- Transaction history search / type / status / date filters
- PIN hashing is salted and verifiable

`widget_test.dart`
- Login form shows validation error for an invalid email
- Bottom navigation switches through all five tabs

## Status of this delivery

These tests were **written but NOT executed** by the author: the environment used to generate the project had no Flutter SDK or network access to install one. Please run `flutter analyze` and `flutter test` after setup. If anything fails, it is most likely a small compile or test-expectation issue to fix, not a design problem.

## Manual checklist

1. Splash -> onboarding (Skip / Next / Get Started, language toggle) -> login.
2. Demo login; dashboard shows PKR 25,000; hide/show balance works.
3. Send PKR 500 to Ahmed via the form: review -> PIN 1234 -> receipt; balance 24,500; history shows it first.
4. Wrong PIN shows an error; 3 wrong PINs lock for 30 s.
5. Send PKR 30,000 twice -> second shows insufficient balance.
6. Bills: choose Electricity, tap a sample reference, fetch, pay. Unknown reference -> "not found".
7. Recharge: number auto-detects network; amount chips; pay.
8. Voice (typed or spoken): every command listed in README; "send money to Ali" asks for the amount; "no" cancels; "cancel" at any point cancels.
9. Settings: switch to Urdu (RTL layout), large text, high contrast, reset demo data.
10. Profile: edit profile, change password (current `demo1234`), change PIN, logout, log in again (session persistence: close and reopen the app while logged in).
