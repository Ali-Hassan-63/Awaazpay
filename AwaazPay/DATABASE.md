# AwaazPay - Database design

Two interchangeable implementations of `DataRepository`: `DemoRepository` (local JSON in SharedPreferences) and `FirebaseRepository` (Cloud Firestore). All timestamps are stored as epoch milliseconds. Currency is always `PKR`.

## Firestore collections

| Collection | Doc id | Fields | Access |
|---|---|---|---|
| `users` | uid | uid, name, email, phone, language, createdAt, **pinHash** (`salt:sha256`, never plaintext) | owner read/write; no delete |
| `wallets` | uid | userId, balance (number), currency `PKR`, updatedAt | owner read; create <= 25,000; update only if balance decreases and stays >= 0 |
| `transactions` | idempotency key (UUID) | id, userId, type (`sendMoney`/`billPayment`/`mobileRecharge`), amount, recipientName, recipientPhone, description, status (`successful`/`pending`/`failed`), timestamp, reference, meta{} | owner read; create with validation; **immutable** |
| `recipients` | auto | userId, name, phone, lastUsed | owner only |
| `notifications` | auto | userId, title, body, createdAt | owner only |
| `bills` | - | reserved read-only reference data (simulated biller directory currently lives in `BillService`) | read-only |

Indexes (`firebase/firestore.indexes.json`): `transactions(userId asc, timestamp desc)`, `notifications(userId asc, createdAt desc)`.

## Integrity

- **Atomic update:** `runTransaction` reads the wallet, checks funds, updates the wallet, writes the ledger row and a notification in one commit.
- **Duplicate protection:** the transaction document id *is* the request's idempotency key; a retry/double-tap returns the existing row instead of debiting twice. (Demo repository checks `meta.idempotencyKey`.)
- **Isolation:** every rule checks `request.auth.uid` against the owning uid / `userId`.
- **No plaintext PIN:** PIN is hashed with a random salt + 3000 SHA-256 rounds before storage.

## Demo repository

One JSON document under key `demo_state_v1`: loggedIn, user, passwordHash, pinHash, balance, recipients[], transactions[]. "Reset demo data" re-seeds it (balance 25,000; recipients Ali/Ahmed/Sara/Usman; 8 sample transactions incl. one pending and one failed).
