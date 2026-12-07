# Audit Recommendation Status

Step 1 — reconciliation of every audit recommendation with the app.
First written on 2 December 2026 before the roadmap; **statuses updated the
same day after the roadmap was built** (version 1.0.0+1, 96 tests passing).
See `IMPLEMENTATION_CHANGELOG.md` for what changed.

Sources: the eleven documents in this folder, plus `FINAL_QA_REPORT.md`,
`TECHNICAL_AUDIT.md`, `UI_UX_AUDIT.md` and `RELEASE_CHECKLIST.md` in the
project root, plus the code review of 2 December.

**Status key:** Done · Partial · Missing · Blocked (needs something outside
the app) · Decided (owner has ruled on it) · Not code (a business action).

## Already implemented — no action

| Recommendation | Where | Status |
|---|---|---|
| Store PINs hashed | `lib/data/pin.dart` | Done |
| Enforce staff permissions | `Access`, `LedgerNotifier`, router guard | Done (see open items 4–5 below) |
| Receipt print and PDF | `txn_detail_screen.dart` | Done |
| Backup the ledger off the phone | Backup file save / restore | Done as a stop-gap |
| Storage that scales with history | `sqlite_repository.dart` | Done |
| 4.5:1 colour contrast | `theme.dart` | Done |
| Layout at small sizes and 2× text | `test/screens_test.dart` | Done |
| Bangla system text, portrait lock, re-lock in background | `app.dart`, `main.dart` | Done |
| App icon, splash, app name | Android / iOS resources | Done |
| Release build reads a real keystore when present | `android/app/build.gradle.kts` | Done (key itself missing) |
| No permissions, no network calls | Verified on the release APK | Done |
| Honest labelling of demo login and backup limits | OTP and backup screens | Done |

## Production blockers named in the audits

| # | Recommendation | Source | Status | Note |
|---|---|---|---|---|
| B1 | Real authentication | Readiness, QA | **Decided / Blocked** | Owner: keep demo login until the backend is ready. Blocks a public launch, not a pilot |
| B2 | Release signing key | QA, Readiness | **Missing — owner action** | Commands in `RELEASE_CHECKLIST.md` |
| B3 | Privacy policy, reachable in the app | Readiness | **Partial** | Draft page in the app, marked as a draft. Still needs the business name, legal review and a public URL for the store |
| B4 | Terms of use | Readiness | **Partial** | Same as B3 |
| B5 | Support contact in the app | Journey, Readiness | **Built, hidden** | Appears once a number is given at build time (`--dart-define=SUPPORT_PHONE=…`) |
| B6 | Crash and usage reporting | Journey, Readiness, Risks | **Partial** | On-device problem log done; the user can copy or send it from Help. Remote reporting and any usage figures still need a service, the internet permission and a privacy disclosure |
| B7 | Legal entity named | Readiness | **Not code** | |
| B8 | Brand / trademark check | Readiness | **Not code** | |

## Customer-facing recommendations

| # | Recommendation | Source | Status | Note |
|---|---|---|---|---|
| C1 | Quick credit entry without products ("দিলাম / পেলাম") | Overview, Journey, Prioritization, Risks | **Done** | "দ্রুত লিখুন" on Home and on a customer's khata |
| C2 | Daily cash-sales total in one entry | Journey, Prioritization | **Done** | Same mechanism as C1 |
| C3 | Automatic cloud backup, restore on a new phone | Journey, Prioritization, Risks | **Blocked** | Needs backend and real accounts |
| C4 | Prompt users to save a backup file | Risks, Readiness | **Done** | Home card for the owner after 7 days without a file |
| C5 | Encrypt the backup file | Readiness | **Missing** | |
| C6 | Evening "today's hisab" prompt | Journey, GTM | **Missing** | Needs a notifications package and Android's notification permission |
| C7 | Invite a neighbouring shop | Journey, GTM | **Blocked** | Needs a store listing link to share |
| C8 | Smaller download | Journey, Prioritization | **Done** | Per-CPU APKs are 20–23 MB instead of 61.8 MB; the app bundle builds |
| C9 | Offer only supported shop types | Journey, Prioritization | **Open decision** | Product choice for the owner |
| C10 | App-sent SMS in the shop's name | Competitor, Business model | **Blocked** | Needs SMS gateway and backend |
| C11 | Payment collection for a paid plan | Business model, Financial | **Blocked** | Needs backend, a payment provider and a decision on price |
| C12 | Trade-specific stock (expiry, sizes) | UVP, Prioritization | **Deferred** | Only if a niche is chosen after the pilot |
| C13 | Payments / QR, loans | Competitor | **Won't (now)** | Licensed partner required |
| C14 | iOS, dark theme, landscape | QA, Prioritization | **Won't (now)** | No evidence of need |

## Defects found in the 2 December code review

| # | Issue | Status |
|---|---|---|
| D1 | Unlimited PIN guesses on the lock screen | **Fixed** — growing wait after five wrong PINs |
| D2 | "Forgot PIN" lets anyone with the demo code in as owner | **Blocked** by B1 |
| D3 | Backup file is plain text | Same as C5 |
| D4 | Staff see cash, receivable and payable figures they have no permission for | **Fixed** for shop-wide totals. One person's balance is still visible on that person's khata |
| D5 | Staff see buttons that lead to the "no permission" page | **Fixed** |
| D6 | After a restore the screen says no backup was ever made | **Fixed** for files saved from now on |
| D7 | Times show "AM / PM" in English | **Fixed** |

## Operational and administrative recommendations

| # | Recommendation | Status | Note |
|---|---|---|---|
| O1 | Support line and standard answers | Not code | Owner |
| O2 | Admin tools (look up a shop, backup status) | Blocked | Backend |
| O3 | Signed app-bundle release process, staged rollout | Partial | Checklist exists and the bundle builds; no key, no store account |
| O4 | Owner-visible history of edits and deletions | Missing | |
| O5 | Verify Android device backup really restores | Not tested | Needs a second device and Google account |
| O6 | Test on a real phone, a real printer, with TalkBack | Not tested | Owner / field |
| O7 | Incident plan for data loss or breach | Not code | |

## Business actions (not code)

| # | Recommendation | Status |
|---|---|---|
| A1 | Observe 10 shopkeepers using the current build | Not started |
| A2 | Interview 20 shopkeepers, including TallyKhata users and ex-users | Not started |
| A3 | 90-day, one-area pilot with decision points | Not started |
| A4 | Five partner conversations (wholesaler, distributor, MFI) | Not started |
| A5 | Pre-sell a "safe khata" paid plan in the pilot | Not started |
| A6 | Check current competitor prices inside their apps | Not started |
