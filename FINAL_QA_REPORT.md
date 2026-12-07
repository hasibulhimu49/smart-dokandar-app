# Final QA Report — স্মার্ট দোকানদার

Date: 2 December 2026 (third pass, after the product roadmap) · Version 1.0.0+1 · Flutter 3.50.1 / Dart 3.14.0

## Status: READY WITH KNOWN LIMITATIONS

Every problem that could be solved inside the app has been solved. The app is
ready to hand to shopkeepers as a pilot. Two things still stand between it and
the Play Store, and both sit outside the code:

1. **Login is a demo, by decision.** The backend is not finished, so the OTP
   code stays fixed at `1234` and the screen says so. Swap in the real service
   behind `AuthRepository` when the backend is ready.
2. **No release signing key.** The APK is signed with debug keys. The build
   uses a real keystore as soon as `android/key.properties` exists
   (steps in [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md)).

A third pass built the approved product roadmap: quick entry without goods,
a limit on PIN guessing, a tighter staff view, a backup reminder, an
on-device problem log, and draft privacy and terms pages. Detail is in
[docs/product-audit/IMPLEMENTATION_CHANGELOG.md](docs/product-audit/IMPLEMENTATION_CHANGELOG.md).

## Summary numbers

| | |
|---|---|
| Screens reviewed | 35 (34 routes + start-up splash), plus the quick-entry sheet |
| Screens changed during polish | About 22 directly; all through shared widgets, colours and Bangla system text |
| Issues found | 37 (28 in the first pass, 9 in the second) |
| Issues fixed | 37 |
| Known limitations remaining | 8 (3 block a public release) |
| `flutter analyze` | No issues found |
| `flutter test` | 96 of 96 passed |
| `flutter build apk --release --split-per-abi` | Succeeded; 20.3, 22.0 and 23.4 MB (was one 61.8 MB file) |
| `flutter build appbundle --release` | Succeeded, 60.3 MB |
| Release APK on emulator | Installed over the previous build, existing data moved to the new database, ran correctly |

## What the second pass fixed

| Was a limitation | Now |
|---|---|
| PIN stored as typed | Stored only as a salted, repeatedly hashed value. Old PINs are converted the first time they are used |
| Staff permissions recorded but not enforced | Each staff member can have their own PIN. Opening the app with it limits them to their permissions: forbidden pages show a refusal screen, forbidden actions are refused at the data layer, and the menu hides owner-only items. The owner can lock the app before handing the phone over |
| No PDF or printing | Receipt screen has **Print** (system print dialog) and **PDF** (share sheet). Bangla renders correctly |
| No backup | **Save backup file** writes the whole ledger to a file the user places anywhere (Drive, another phone). **Restore from backup file** brings it back after a confirmation. Android's own device backup is also enabled |
| Main button contrast 3.8:1 | Buttons and green links use the darker brand green, 5.5:1 |
| Whole ledger rewritten on every save | SQLite database; a save writes only the rows that changed. One more entry on a 30,000-entry ledger takes about 11 ms in the test |
| Text scale above 1.5× untested | Every route now also passes at 2× text; one overflow on the report screen was found and fixed |
| Section headings cramped on the More screen | Spacing increased |
| iOS could not open SMS / phone / web links | Link schemes declared in `Info.plist` (still not built) |

Old data is carried over: on first launch the previous saved ledger is moved
into the database, and only then removed from the old location.

## Commands run from the project root

| Command | Result |
|---|---|
| `flutter clean` | OK |
| `flutter pub get` | OK |
| `flutter analyze` | No issues found |
| `flutter test` | All 96 passed |
| `flutter doctor -v` | Flutter, Android toolchain, devices OK. Xcode incomplete and CocoaPods missing, so **iOS was not built or tested** |
| `flutter build apk --release --split-per-abi` | Built three APKs in `build/app/outputs/flutter-apk/` |
| `flutter build appbundle --release` | Built `build/app/outputs/bundle/release/app-release.aab` |
| `adb install -r` + launch | Success on Pixel 9a emulator (1080×2424) |

## Tests

| File | Tests | Covers |
|---|---|---|
| `test/ledger_test.dart` | 25 | Sale, purchase, payment, expense, delete, stock and cash rules |
| `test/widget_test.dart` | 5 | Sign-in flow and routing gates |
| `test/screens_test.dart` | 11 | Every route at 320×568, 360×640 with 1.5× text, 412×915 with 2× text, 600×1024, and with an empty ledger; all sheets; double-tap; PIN lock; old storage |
| `test/storage_test.dart` | 9 | Database round trip and ordering, writes only changed rows, deletes, migration from old storage, damaged data set aside, speed with 30,000 entries |
| `test/access_test.dart` | 11 | PIN hashing and upgrade, owner and staff sign-in, every restricted action refused, page restrictions, trimmed menu, backup encode / decode / restore |
| `test/roadmap_test.dart` | 35 | Wrong-PIN wait, Bangla time of day, quick entry, staff view for seller / buyer / manager, backup reminder, problem log, privacy and terms pages |

## How each screen was checked

- **Auto** — opened by the automated sweep at all five configurations above.
- **Device** — opened and used by hand on the Android emulator.

| # | Screen | Auto | Device | Navigation | Interaction | Validation | Loading | Empty | Error |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Splash / start-up | ✓ | ✓ | ✓ | — | — | ✓ | — | ✓ retry; damaged-data message |
| 2 | Login (mobile number) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 3 | OTP (demo, labelled) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 4 | Shop setup | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 5 | PIN lock (owner or staff) | ✓ | ✓ | ✓ | ✓ | ✓ wrong PIN | — | — | ✓ |
| 6 | Permission refused | ✓ | ✓ | ✓ | ✓ | — | — | — | — |
| 7 | Home dashboard | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | ✓ |
| 8 | Alerts | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | — |
| 9 | New sale | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 10 | Purchase | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 11 | Stock list | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | — |
| 12 | Product detail | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 13 | New product | ✓ | ✓ opened | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 14 | Edit product | ✓ | ✓ opened | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 15 | Customers list | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 16 | Customer ledger | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | ✓ |
| 17 | Customer payment | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 18 | Suppliers list | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 19 | Supplier ledger | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | ✓ |
| 20 | Supplier payment | ✓ | ✓ | ✓ | ✓ | ✓ over-payment refused | ✓ | — | ✓ |
| 21 | Money overview | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 22 | Expenses | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| 23 | All transactions | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | — |
| 24 | Transaction detail / receipt | ✓ | ✓ print and PDF | ✓ | ✓ | — | ✓ | — | ✓ |
| 25 | Business report | ✓ | ✓ | ✓ | ✓ | — | — | ✓ | — |
| 26 | Due reminders | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ | ✓ |
| 27 | Staff | ✓ | ✓ add with PIN | ✓ | ✓ | ✓ PIN must be unique | ✓ | ✓ | ✓ |
| 28 | Shop details | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 29 | Receipt settings | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 30 | Security & PIN | ✓ | ✓ set, clash, remove | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| 31 | Data & backup | ✓ | ✓ save and restore | ✓ | ✓ | ✓ wrong file refused (test) | ✓ | — | ✓ |
| 32 | Help | ✓ | ✓ | ✓ | ✓ | — | — | — | — |
| 33 | More menu | ✓ | ✓ owner and staff views | ✓ | ✓ | — | — | — | — |

Responsive: all rows passed the five-configuration sweep. Portrait only.

## Checked by hand on the release build (second pass)

- Existing ledger appeared unchanged after the upgrade to database storage, and again after a restart.
- Receipt → Print opened the system print preview with correct Bangla; PDF opened the share sheet with `receipt-1006.pdf`.
- Backup file saved to Downloads (12 KB, checked on disk), then restored through the file picker after the confirmation dialog.
- Staff member added with a PIN; setting the owner PIN to the same digits was refused.
- Signed in with the staff PIN: the purchase page showed the refusal screen, and the menu showed only what a seller may use.
- Locked from the menu, signed back in as owner: full menu returned.

## Checked by hand on the release build (third pass)

- Installed over the previous build: shop, customers and entries unchanged.
- Quick entry of ৳275 on credit: sales and receivable rose by ৳275, cash did not move, the receipt opened correctly.
- Five wrong PINs showed the countdown; it survived closing the app; the field took the cursor back when it ended.
- Seller's PIN: no cash, receivable, payable or stock value; no purchase, new-product or stock-add buttons.
- Backup reminder on Home; privacy page with its draft notice; Help with the problem log.

Itemised sale, purchase, payments, printing and backup restore were not
repeated by hand in this pass; the automated tests cover them.

## Not tested — stated rather than assumed

- iOS (toolchain not installed on this machine).
- A real phone; only the emulator was used.
- A physical printer; only the system print preview was reached.
- Android's automatic device backup and restore (needs a Google account and a second install).
- Sending a real SMS or WhatsApp message; sample customers have no phone numbers by design.
- TalkBack screen reader, by ear.
- The launcher icon on the launcher itself (the app drawer would not open under automation).
- The support row and the "send report by WhatsApp" button, which stay hidden until a support number is configured.

## Known limitations

| # | Limitation | Blocks public release? |
|---|---|---|
| 1 | Demo OTP login, code always 1234 — kept on purpose until the backend exists | **Yes** |
| 2 | No release keystore — signed with debug keys | **Yes** |
| 3 | While the login is a demo, "Forgot PIN" lets anyone who knows the demo code back in as owner. Staff restrictions become fully trustworthy only with real login | No, but know it |
| 4 | Backup is a file the user saves by hand; no online sync or multi-device use (needs the backend) | No |
| 5 | Portrait only, light theme only (matches the design references) | No |
| 6 | iOS not built | Only for iOS |
| 7 | Privacy notice and terms are draft wording: no business name, not reviewed by a lawyer, no public web address | **Yes** |
| 8 | No way to see crashes or usage from outside the phone; the problem log reaches support only if the user sends it. No support number configured yet | No, but it limits what a pilot can teach |

See [UI_UX_AUDIT.md](UI_UX_AUDIT.md), [TECHNICAL_AUDIT.md](TECHNICAL_AUDIT.md)
and [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) for detail.
