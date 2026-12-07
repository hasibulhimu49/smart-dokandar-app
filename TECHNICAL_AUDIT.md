# Technical Audit — স্মার্ট দোকানদার

Date: 2 December 2026 (third pass) · Flutter 3.50.1 · Dart 3.14.0

## Architecture

```
lib/
  app/        theme, router (go_router), tab shell, app root
  core/       formatting, labels, launch helpers, shared widgets
  data/       models, business rules (ledger_ops), PIN hashing (pin),
              backup files (backup), storage (repositories, sqlite_repository),
              providers, sample data
  features/   auth, home, sales, parties, inventory, money, reports, staff, settings
```

- **State:** `flutter_riverpod`. One `LedgerNotifier` holds an immutable
  `LedgerData`; every change goes through a pure function in
  `lib/data/ledger_ops.dart` that returns new state or throws `LedgerException`.
- **Permissions:** `LedgerNotifier` checks who is using the app before every
  change, so a restricted action is refused even if a screen forgets to hide
  it. `Access.mayOpen` guards pages in the router.
- **Routing:** one `GoRouter`; a single redirect handles signed-out, no-shop,
  locked and not-permitted states.
- **Storage:** SQLite (`lib/data/sqlite_repository.dart`). One row per
  customer, supplier, product, transaction, stock movement and staff member.
  A save compares the new ledger with the last one written and touches only
  changed rows, inside one database transaction.
- **Repositories are interfaces.** A server-backed `LedgerRepository` or
  `AuthRepository` can replace the on-device ones without touching screens.

## Dependencies

| Package | Used for |
|---|---|
| `flutter_riverpod`, `go_router`, `material_ui`, `cupertino_icons` | App framework |
| `sqflite`, `path` | Ledger database |
| `shared_preferences` | Demo sign-in session; reading the ledger saved by the earlier version |
| `crypto` | PIN hashing |
| `pdf`, `printing` | Receipt PDF and printing |
| `file_picker` | Saving and opening backup files |
| `url_launcher` | Hand-off to SMS, dialler, WhatsApp |
| `sqflite_common_ffi` (dev) | Database tests on the desktop |

## Static analysis and tests

| Check | Result |
|---|---|
| `flutter analyze` | No issues found |
| Suppressed warnings (`// ignore`) | None |
| `print` / TODO / FIXME | None |
| Tests | 96 passed: 25 business rules, 5 sign-in and routing, 11 screens, 9 storage, 11 access and backup, 35 roadmap features |

## Issues found and fixed

First pass (1–20):

| # | Issue | Fix |
|---|---|---|
| 1 | Save handlers could run twice on a fast double tap | `SubmitOnce` mixin, used by all forms |
| 2 | Login and OTP could be submitted again while in progress | Busy guards |
| 3 | Sample data could be added twice | Guard in `LedgerNotifier.addSampleData` |
| 4 | Reminder sheet disposed its text controller while still in use | Stateful widget owns the controller |
| 5 | Cash-reconcile dialog never disposed its controller | Own stateful form |
| 6 | Party lists recomputed each balance by scanning all transactions | Single-pass `dues` map |
| 7 | Transactions screen built every row up front | Paged, 60 at a time |
| 8 | Logo decoded at full size for a 36 px slot | `cacheWidth` set |
| 9 | Unknown routes showed the framework error page | Custom error screen |
| 10 | Built-in widget text was English | Bangla localisation |
| 11 | Landscape untested | Portrait lock |
| 12 | PIN was only asked at cold start | Re-lock after 1 minute in background |
| 13 | Unreadable saved data was silently replaced by an empty ledger | Set aside; user is told |
| 14 | Dead code | Removed |
| 15 | "Billed" total in the party ledger used a fragile calculation | Explicit switch on transaction type |
| 16 | Layout overflows on small screens | Shared `Figure` and `Trailing` widgets |
| 17 | Android 11+ could not open SMS, dialler or WhatsApp links | `<queries>` in the manifest |
| 18 | Release build hard-wired to debug signing | Reads `android/key.properties` when present |
| 19 | Default launcher icon, blank splash, wrong iOS display name | Replaced |
| 20 | Template TODO comments in Gradle file | Removed |

Second pass (21–29):

| # | Issue | Fix |
|---|---|---|
| 21 | PIN kept as typed | `lib/data/pin.dart`: random salt, 5,000 rounds of SHA-256; legacy PINs re-saved on first use |
| 22 | Staff permissions not enforced | Staff PINs, `Access`, checks in `LedgerNotifier`, router guard, trimmed menu, lock button |
| 23 | Whole ledger re-encoded and rewritten on every save | Row-level SQLite storage with automatic migration |
| 24 | No way to get data off the phone | Backup file save and restore (`lib/data/backup.dart`); Android device backup enabled |
| 25 | No PDF or print | Receipt rendered from the on-screen card, so Bangla shaping is correct |
| 26 | Primary colour failed 4.5:1 against white | Scheme primary is now #047857 |
| 27 | Report header overflowed at 2× text | Header wraps |
| 28 | iOS link schemes not declared | `LSApplicationQueriesSchemes` added |
| 29 | Refusal and not-found pages showed a "+" icon on the button | Fitting icons |

## Security review

| Item | Finding |
|---|---|
| Secrets in the repository | None. No API keys, tokens or keystores |
| Test credentials | The demo OTP `1234` is a named constant in `lib/data/repositories.dart`, shown on the OTP screen. Kept on purpose until the backend exists |
| PIN storage | Salted, iterated hash. A 4-digit PIN has only 10,000 possibilities, so the hash stops casual reading of the data, not a determined attacker with the database file |
| PIN guessing | Five free tries, then a wait that doubles from 30 seconds to 15 minutes. The count is stored with the ledger and survives a restart. It does not protect against someone who clears the app's data or uses "Forgot PIN" |
| Staff restrictions | Enforced in the data layer and the router; totals and buttons outside a person's permissions are also hidden. Bypassable through "Forgot PIN" while the login is a demo; closes when real login arrives |
| Problem log | Up to 50 entries in app preferences: time, error type and code location. Error messages are not stored, except the framework's own layout messages. Leaves the phone only if the user copies or sends it |
| Legal pages | Draft wording describing actual behaviour; not legally reviewed |
| Backup files | Plain JSON containing customer names, phone numbers and the hashed PINs. Users should store them somewhere private |
| Sample data | Sample people have no phone numbers, so a reminder can never go to an invented number |
| Android permissions | The release APK requests none (checked with `aapt dump permissions`). File save and open use the system picker |
| Network | The app makes no network calls |
| Signing files | `key.properties`, `*.jks`, `*.keystore` are git-ignored |

## Performance notes

- Lists are lazy or paged; totals are computed in single passes.
- Saving one more entry on a ledger of 30,000 transactions took about 11 ms in
  `test/storage_test.dart` (desktop SQLite; a phone will be slower but the
  work no longer grows with history).
- Loading still reads the whole ledger into memory at start-up. Fine for
  years of a small shop's data; a very large ledger would eventually want
  on-demand queries.
- Hand-over builds are now one APK per CPU type: 20.3 MB (armeabi-v7a),
  22.0 MB (arm64-v8a), 23.4 MB (x86_64), against 61.8 MB for the single file
  before. The app bundle for Google Play is 60.3 MB on disk; Play delivers
  only the matching part to each phone.

## What still needs the backend

| Feature | Needs |
|---|---|
| Real OTP login | SMS gateway and a server to issue and verify codes |
| Online backup, restore on a new phone without a file, multi-device | Server storage and sync |
| Staff accounts that cannot be bypassed | Real login |
| Sending reminders automatically | SMS / WhatsApp Business API |
| Seeing crashes and usage without the user sending a report | A reporting service, the internet permission and consent wording |

## Platform coverage

- Android: built, installed and run on a Pixel 9a emulator. No physical device.
- iOS: icons, display name and link schemes updated; **not built** — Xcode is
  incomplete and CocoaPods is missing on this machine.
