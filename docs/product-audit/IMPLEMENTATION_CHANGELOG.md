# Implementation Changelog

What was built from `IMPLEMENTATION_ROADMAP.md` after its approval on
2 December 2026. IDs match `PRODUCT_GAP_ANALYSIS.md`.

## Status

**All six modules are built and tested.** Nothing that needs a backend or an
outside service was built or simulated.

| | Before | After |
|---|---|---|
| Version | 1.0.0+1 | 1.0.0+1 (not bumped; nothing was published) |
| `flutter analyze` | No issues | No issues |
| `flutter test` | 61 of 61 passed | 96 of 96 passed |
| Download for one phone | 61.8 MB (one APK for all phones) | 20.3–23.4 MB (one APK per CPU type) |
| App bundle for Google Play | Not built | Builds, 60.3 MB (Play serves each phone its own part) |
| Permissions requested | None | None |

Defaults used where a question in the roadmap was left unanswered:

| Question | Default applied |
|---|---|
| Support phone number | None configured, so the app shows no support contact. Add one at build time (see module 5) |
| Business name for the legal pages | Not printed. Both pages carry a visible "draft" notice |
| Crash reporting service | On-device log only |
| Shop types | Left as they were |

## Module 1 — Lock-screen protection (D1)

- Five wrong PINs start a 30-second wait. Each further wrong PIN doubles it,
  up to 15 minutes.
- While waiting, every PIN is refused, including the right one, and the field
  is switched off. The screen counts down in Bangla.
- The count is saved with the ledger, so closing the app does not clear it.
  A correct PIN (owner or staff) resets it.
- When the wait ends the PIN field takes the cursor back by itself.

Files: `lib/data/models.dart` (`AppSettings.pinFails`, `pinLockedUntil`),
`lib/data/providers.dart` (`SessionNotifier.waitAfter`, `lockWait`, `unlock`),
`lib/features/auth/auth_screens.dart`.

**Not closed:** "Forgot PIN" still lets anyone who knows the demo code back in
as owner (D2). That closes only with real login.

## Module 2 — Small corrections (D6, D7)

- A backup file now records the day it was made, so after a restore the
  backup page shows that date instead of "never".
- Times read `সকাল ১০:৩০`, `রাত ৮:১৫` and so on. No more "AM / PM".

Files: `lib/features/settings/settings_screens.dart`, `lib/core/format.dart`.

Backup files saved by the earlier build do not carry a date. Restoring one of
those still shows "no backup yet", and the new home-screen reminder will ask
for a fresh file.

## Module 3 — Quick entry (C1 + C2)

A sale can now be written by its amount alone.

- **Home → "দ্রুত লিখুন"**: amount, whether it was paid in full, not at all or
  in part, an optional customer and an optional note. One line for the day's
  cash sales, or "Rahim took ৳200".
- **Customer's khata → "দ্রুত বাকি লিখুন"**: the same sheet, already set to
  that customer and to credit.
- Rules are the same as an itemised sale: credit needs a customer, and the
  amount received cannot exceed the bill. Stock is never touched.
- It counts as a sale everywhere: today's total, cash in hand, the customer's
  due, the transaction list and filters, the receipt (print, PDF, copy),
  reminders and deletion.
- The report says how many sales were written without goods and their value,
  and that they are not in the "top items" list.
- Help has a new entry explaining it.
- The itemised sale screen is unchanged.

Files: `lib/data/ledger_ops.dart` (`recordQuickSale`), `lib/data/providers.dart`
(`addQuickSale`, needs the selling permission),
`lib/features/sales/quick_sale_sheet.dart` (new), `lib/core/labels.dart`,
`lib/features/home/home_screen.dart`,
`lib/features/parties/party_ledger_screen.dart`,
`lib/features/money/txn_detail_screen.dart`, `lib/features/reports/report.dart`.

Worth knowing: profit in the report is sales minus purchases minus expenses,
so quick sales do not distort it. A shop that uses only quick entry will see
its stock numbers stay still, because nothing tells the app what left the
shelf.

## Module 4 — Staff view (D4 + D5)

Without the **reports** permission a staff member no longer sees:

- cash in hand, total receivable and total payable on Home;
- the total-due card on the customer list, supplier list and reminders page;
- the total stock value on the stock page;
- "what the shop owes" alerts, on Home and on the alerts page;
- the total-due figure on the More page.

Buttons for work a person may not do are now hidden instead of leading to the
refusal page:

| Needs permission | Hidden without it |
|---|---|
| Sell | New sale, quick entry, add or edit customer, receive payment |
| Buy | Purchase, add or edit supplier, pay supplier, add or adjust stock |
| Buy or price | New product |
| Price | Edit product |
| Expense | Add expense |
| Delete | Delete menus on transactions, products, customers and suppliers |

The refusal page and the data-layer checks remain underneath as a safety net.

Files: `lib/features/home/home_screen.dart`, `home/alerts.dart`,
`parties/party_list_screen.dart`, `parties/party_ledger_screen.dart`,
`parties/reminder.dart`, `inventory/stock_screen.dart`,
`inventory/product_detail_screen.dart`, `money/expense.dart`,
`money/money_screen.dart`, `money/transactions_screen.dart`,
`money/txn_detail_screen.dart`, `settings/more_screen.dart`.

**Left as it was:** a staff member can still open one customer's or one
supplier's khata and see that person's balance, and can see a product's buying
price on its detail page. Hiding those would need a decision about what a
seller must be able to see to do the job.

## Module 5 — Safety and help (C4, B6a, B5, B3/B4)

**Backup reminder (C4).** The owner sees a card on Home when the ledger has
entries and no backup file was saved in the last 7 days. "ব্যাকআপ রাখুন" opens
the backup page; "পরে" hides the card for a day. Staff never see it.

**On-device problem log (B6a).** Unexpected errors are kept on the phone, the
newest 50. Help → "অ্যাপে সমস্যা হলে" shows the count and lets the shopkeeper
copy the report, or send it by WhatsApp once a support number exists. An entry
holds the time, the kind of error and the place in the code. Error messages
are left out because they can quote what was on screen; only the framework's
own layout messages are kept. Nothing is sent on its own, and the app still
requests no internet permission.

**Support contact (B5).** Built, and hidden until a number is given:

```
flutter build apk --release --split-per-abi --dart-define=SUPPORT_PHONE=01XXXXXXXXX
```

With a number, "call support" appears on More and Help, WhatsApp on Help, and
the number on both legal pages.

**Privacy notice and terms (B3 / B4).** Two Bangla pages, reachable from More
and from the login screen before signing in. They describe what this version
actually does: everything stays on the phone, when data leaves it (reminders,
backup files, printing, Android's own device backup, a report the user sends),
and that a lost phone without a backup file means a lost ledger. Both open
with a notice that the text is a draft, has not been seen by a lawyer and does
not yet name a responsible business.

Files: `lib/data/backup.dart` (`backupDue`), `lib/data/error_log.dart` (new),
`lib/core/support.dart` (new), `lib/features/settings/legal_screens.dart`
(new), `lib/main.dart`, `lib/app/router.dart`,
`lib/features/home/home_screen.dart`, `settings/settings_screens.dart`,
`settings/more_screen.dart`, `auth/auth_screens.dart`.

**Still needed from the owner:** a support number; the business name and
contact; a lawyer's review of both pages; a public web address for the privacy
notice (Google Play asks for one).

## Module 6 — Release packaging (C8)

- `flutter build apk --release --split-per-abi` produces three files. For
  handing over in person, `app-arm64-v8a-release.apk` (22.0 MB) fits almost
  all current phones; `app-armeabi-v7a-release.apk` (20.3 MB) is for older
  32-bit phones.
- `flutter build appbundle --release` produces the file Google Play wants.
- Both are still signed with debug keys until a release keystore exists.

## Tests added

`test/roadmap_test.dart`, 35 tests:

| Area | Tests |
|---|---|
| Wrong-PIN wait: length, refusal while waiting, reset, survives restart, lock screen | 5 |
| Bangla time of day; backup file date | 2 |
| Quick entry: rules, cash, part payment, refusals, delete, report, receipt, permission, three walk-throughs | 11 |
| Staff view: alerts, seller, buyer, manager | 4 |
| Backup reminder: rule, snooze, owner sees it, staff do not | 4 |
| Problem log: no user text, framework message, cap of 50, damaged log, version matches, Help page | 6 |
| Privacy and terms: open at every sign-in stage, from login, on More | 3 |

`test/screens_test.dart` now also opens a quick sale's receipt, the two legal
pages and both quick-entry sheets at every screen size and text size.

## Regression check

Run after the last change:

| Check | Result |
|---|---|
| `flutter clean`, `flutter analyze` | No issues |
| `flutter test` | 96 of 96 passed |
| `flutter build apk --release --split-per-abi` | Three APKs built |
| `flutter build appbundle --release` | Built |
| Permissions in the APK | None requested |

By hand on the emulator, release build installed over the previous one:

- The existing shop, customers and entries were all still there.
- Quick entry: ৳275 on credit to a customer. Today's sales and total
  receivable rose by ৳275, cash did not move, the entry appeared in today's
  list with a Bangla time, and its receipt opened with bill, paid and due.
- Backup reminder card showed on Home for the owner.
- More listed the privacy notice and terms; the privacy page opened with its
  draft notice. Help showed the new quick-entry answer and "no problems
  recorded".
- Owner PIN set. Five wrong PINs brought up the countdown; closing and
  reopening the app kept it; after it ran out the field took the cursor back.
- Signed in with a seller's PIN: Home showed today's sales only, with the sale
  and quick-entry buttons and no purchase button; the stock page had no "new
  product", no stock-add buttons and no stock value; the supplier list had no
  total and no "new supplier".

**Not re-checked by hand in this round** (covered by automated tests only):
itemised sale, purchase, payments, receipt printing and PDF, backup save and
restore. They were checked by hand on the previous build and their code paths
were not changed, apart from the backup file now carrying its date.

**Not tested at all:** a real phone, a real printer, TalkBack, Android device
backup and restore, iOS. The support row and the WhatsApp report button were
only tested in their hidden state, since no number is configured.

The emulator is left with an owner PIN of 1111 and a test staff member whose
PIN is 2222.

## Not built — waiting

| Item | Waiting on |
|---|---|
| B1 real login; D2 "Forgot PIN" bypass | Backend and SMS gateway |
| C3 automatic cloud backup | Backend, accounts, hosting |
| C11 paid plan | Backend, payment provider, price decision |
| B6(b) remote crash and usage reporting | Service account, consent wording |
| C7 invite a neighbour | Store listing address |
| B2 release keystore | Owner |
| B7, B8, legal review | Owner and counsel |

P2 items (password on the backup file, evening summary, history of edits and
deletions) were not started; they need a separate approval.
