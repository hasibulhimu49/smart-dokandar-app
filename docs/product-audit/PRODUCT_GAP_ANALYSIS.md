# Product Gap Analysis

Step 2 — every missing or incomplete requirement, prioritised.
IDs match `AUDIT_RECOMMENDATION_STATUS.md`.

**This is the analysis as written before the build.** The items in the
"Buildable now" column of the summary for P0 and P1 have since been built;
current status is in `AUDIT_RECOMMENDATION_STATUS.md`.

**Priorities:** P0 critical production blocker · P1 essential for the first
launch (the pilot) · P2 important after launch · P3 future.

**Complexity:** S = up to half a day · M = one to two days · L = a week or
more. Estimates are for the app work only.

**"Launch" here means two things**, and the priority depends on which:
the **pilot** (invited shops, APK handed over in person) and the **public
launch** (Google Play). The pilot is what the strategy recommends first.

## P0 — critical production blockers

### B2 · Release signing key
- **Problem:** builds are signed with debug keys.
- **Business justification:** Google Play rejects them; a key cannot be changed after first upload.
- **Customer value:** none directly; enables updates.
- **Technical impact:** none in code; the build already reads `android/key.properties`.
- **Dependencies:** owner creates and safeguards the keystore.
- **Complexity:** S (owner, 15 minutes).

### B3 / B4 · Privacy policy and terms of use
- **Problem:** the app stores customers' names, numbers and debts and says nothing about it.
- **Business justification:** store requirement; the 2025 data protection ordinance; trust.
- **Customer value:** knows where the data is and who is responsible.
- **Technical impact:** two static Bangla screens under "আরও"; a link on the login screen. No data model change.
- **Dependencies:** legal entity name and contact (B7); wording reviewed by a lawyer; a public URL for the store listing.
- **Complexity:** S for the screens with draft text. Legal review is outside the app.

### B5 · Support contact
- **Problem:** a stuck user has nobody to ask.
- **Business justification:** silent churn; the pilot depends on hearing problems.
- **Customer value:** one tap to call or WhatsApp a person.
- **Technical impact:** one row on the More and Help screens using the existing `launch.dart` helpers.
- **Dependencies:** a phone / WhatsApp number from the owner.
- **Complexity:** S.

### D1 · Limit PIN guesses
- **Problem:** unlimited tries, auto-submitted at four digits.
- **Business justification:** staff restrictions are a selling point and can currently be defeated by patience.
- **Customer value:** the owner's PIN actually protects the accounts.
- **Technical impact:** wrong-try counter and a growing wait, kept across restarts; lock screen shows the remaining wait. Touches `SessionNotifier`, `LockScreen`, `AppSettings`.
- **Dependencies:** none.
- **Complexity:** S.

### B6 · See crashes and usage
- **Problem:** after hand-over there is no way to know if the app fails or is used.
- **Business justification:** every pilot decision (retention, activation) needs this.
- **Customer value:** problems get fixed.
- **Technical impact — two levels:**
  - *(a) On-device error log*, no service: uncaught errors are written to the database and can be sent to support from the Help screen. No internet permission. **Buildable now.**
  - *(b) Remote crash and usage reporting*: needs a third-party service account, the INTERNET permission, consent and a privacy disclosure. **Needs an owner decision and account.**
- **Dependencies:** (b) depends on B3 and on choosing a service.
- **Complexity:** (a) S–M · (b) M once the account exists.

### B1 · Real authentication — *public launch only*
- **Problem:** fixed OTP code; "Forgot PIN" (D2) lets anyone in as owner.
- **Decision on record:** keep the demo until the backend is ready.
- **Dependencies:** backend, SMS gateway.
- **Complexity:** M in the app once an API exists (`AuthRepository` is already an interface).
- **Not buildable now.**

### C3 · Automatic cloud backup — *public launch only*
- **Problem:** a lost phone loses the ledger unless a file was saved by hand.
- **Business justification:** the main trust risk and the main candidate for a paid plan.
- **Dependencies:** backend, real accounts (B1), hosting, privacy compliance.
- **Complexity:** L across app and server.
- **Not buildable now.** C4 below is the interim measure.

### B7 / B8 · Legal entity and brand clearance — *not code*

## P1 — essential for the first launch

### C1 + C2 · Quick entry without products
- **Problem:** a credit sale needs a product to exist. "Rahim took ৳200" cannot be written in two fields; a busy shop cannot record the day's cash sales in one line.
- **Business justification:** the audit's largest activation and retention risk; it is the market leader's core flow.
- **Customer value:** first useful entry in under a minute; totals stay right without itemising.
- **Technical impact:**
  - New rule in `ledger_ops.dart`: a sale with an amount and no items — affects cash, dues and sales totals, never stock.
  - A small "দ্রুত লিখুন" sheet from the home screen and the customer ledger: customer (optional), amount, how much was paid, note.
  - Receipt, transaction list, report and deletion must handle item-less sales.
  - Unit and screen tests.
- **Dependencies:** none. *Recommended to confirm with a few shopkeepers first; it is cheap enough to build before the pilot.*
- **Complexity:** M.

### C4 · Backup reminder
- **Problem:** almost nobody will save a backup file unprompted.
- **Business justification:** one lost ledger damages reputation in a bazaar.
- **Customer value:** a nudge before it matters.
- **Technical impact:** a banner on the home screen when the ledger has entries and no backup was saved in the last 7 days; dismissible for a day. Owner only.
- **Dependencies:** none.
- **Complexity:** S.

### D4 + D5 · Staff see only what their role allows
- **Problem:** a sales-only helper still sees cash in hand, receivables and supplier debts, and buttons that end in a refusal page.
- **Business justification:** "your helper can sell without seeing your accounts" is a candidate value proposition; today it is only half true.
- **Customer value:** owners can hand over the phone with confidence.
- **Technical impact:** home, More, customer / supplier lists and ledgers read `accessProvider` to hide totals and actions. No rule changes.
- **Dependencies:** none.
- **Complexity:** S–M.

### D6 · Correct backup date after a restore
- **Technical impact:** record the date before writing the file. **Complexity:** S.

### D7 · Bangla time of day
- **Technical impact:** `bnTime` in `format.dart` (সকাল / দুপুর / বিকাল / রাত). **Complexity:** S.

### C8 · Smaller download
- **Problem:** one 61.8 MB APK for all phone types.
- **Technical impact:** build per-CPU APKs for the pilot and an app bundle for the store; document in the checklist. No code.
- **Complexity:** S.

### O5 / O6 · Field verification — *not code*
Android device backup restore, a real phone, a real printer, TalkBack.

## P2 — important after launch

| ID | Gap | Why | Depends on | Complexity |
|---|---|---|---|---|
| C5 / D3 | Password-protected backup file | Customer data in a plain file | Encryption package | M |
| C6 | Evening summary notification | Daily habit | Notifications package; Android notification permission | M |
| O4 | History of edits and deletions for the owner | Staff accountability | — | M |
| C9 | Offer only supported shop types | Avoid promising pharmacy / clothing features that do not exist | Owner decision | S |
| C7 | Invite a neighbouring shop | Cheapest acquisition | Store listing URL | S |
| B6(b) | Remote crash and usage reporting | Measure retention at scale | Service account, consent, B3 | M |
| C11 | Paid plan and payment collection | Revenue | Backend, provider, price decision | L |
| O2 | Admin tools | Support at scale | Backend | L |

## P3 — future

| ID | Gap | Depends on |
|---|---|---|
| C10 | App-sent SMS, SMS credits | Backend, SMS gateway |
| C12 | Trade-specific stock | Choosing a niche after the pilot |
| — | Database encryption, fingerprint unlock | — |
| C13 | Payments / QR, finance referrals | Licensed partner |
| C14 | iOS, dark theme, landscape | Evidence of demand |

## Explicitly not recommended

- More reports, more shop types, more permission switches.
- Building the backend before the pilot shows what it must do.
- Any feature whose only purpose is parity with funded competitors.

## Summary

| Priority | Buildable now | Waiting on owner | Waiting on backend / service |
|---|---|---|---|
| P0 | D1, B6(a), B3/B4 screens | B2, B5 number, B7, B8, legal wording | B1, C3 |
| P1 | C1+C2, C4, D4+D5, D6, D7, C8 | O5, O6 | — |
| P2 | C5, O4, C6 | C9 | C7, B6(b), C11, O2 |
