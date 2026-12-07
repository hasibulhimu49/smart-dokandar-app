# Implementation Roadmap

Step 3 — dependency-aware plan. IDs match `PRODUCT_GAP_ANALYSIS.md`.

**Approved on 2 December 2026 and built the same day.** All six modules are
done; see `IMPLEMENTATION_CHANGELOG.md`. The text below is the plan as it was
approved.

## Principles

- Only P0 and P1 items that need **no backend and no outside service** are
  proposed for building now.
- Existing behaviour is preserved; every module ends with the full test suite.
- The established structure is kept: rules in `lib/data/ledger_ops.dart`,
  state in `providers.dart`, screens under `lib/features/`.
- Nothing is faked. Where something needs a server or an account, it is left
  out and listed under "Waiting".

## Proposed build — six modules, in order

| # | Module | Items | Why this order | Effort |
|---|---|---|---|---|
| 1 | **Lock-screen protection** | D1 | Smallest change, closes a security hole in a feature just shipped | S |
| 2 | **Small corrections** | D6 backup date, D7 Bangla time of day | Isolated; clears known defects before larger work | S |
| 3 | **Quick entry** | C1 + C2 | The highest-impact change; touches rules, receipt, list and report, so it goes in while nothing else is moving | M |
| 4 | **Staff view** | D4 + D5 | Builds on module 3's new home-screen action so its visibility is decided once | S–M |
| 5 | **Safety and help** | C4 backup reminder, B6(a) on-device error log, B5 support contact, B3/B4 privacy and terms screens | All live on the Home, More and Help screens | M |
| 6 | **Release packaging** | C8 per-CPU APKs / app bundle; update checklist and QA documents | Last, so it packages the finished work | S |

Total: roughly four to six working days.

### Module detail

**1 · Lock-screen protection**
- After 5 wrong PINs, wait 30 seconds; the wait doubles with each further
  failure, up to 15 minutes. Counter survives closing the app and resets on a
  correct PIN.
- Lock screen shows the remaining wait in Bangla.
- Tests: counter, wait, reset, persistence.

**2 · Small corrections**
- Backup file records its own date, so a restore shows it correctly.
- Times read "সকাল ১০:৩০", "রাত ৮:১৫" instead of AM / PM.

**3 · Quick entry**
- New rule: a sale with an amount and no items. Adds to sales and cash, adds
  the unpaid part to the customer's due, never touches stock. Credit still
  requires a customer; paid cannot exceed the amount.
- "দ্রুত লিখুন" on the home screen and on a customer's ledger: customer
  (optional), amount, amount received, note.
- Receipt, transaction list, filters, report and delete handle item-less
  sales; the report states that such sales carry no item detail.
- The itemised sale screen stays exactly as it is.
- Tests: rules, totals, deletion, screen sweep, a walk-through test.

**4 · Staff view**
- Without the report permission: cash in hand, receivable and payable totals
  and the supplier-debt alert are hidden on Home and More.
- Buttons for work the person may not do are hidden rather than leading to the
  refusal page (which stays as a safety net).
- Tests for a seller, a buyer and a manager.

**5 · Safety and help**
- Home banner for the owner when there are entries and no backup file in the
  last 7 days; "later" hides it for a day.
- Uncaught errors are stored on the phone (last 50, no customer data in the
  text) and can be sent to support from the Help screen.
- Support row on More and Help: call or WhatsApp. **Shown only once a number
  is provided.**
- Privacy and Terms screens in Bangla, reachable from More and from the login
  screen, with draft wording clearly marked for legal review.

**6 · Release packaging**
- Per-CPU APKs for hand-over; app bundle command for the store.
- Update `RELEASE_CHECKLIST.md`, `FINAL_QA_REPORT.md`, `TECHNICAL_AUDIT.md`
  and write `IMPLEMENTATION_CHANGELOG.md`.

## Regression testing (Step 6)

After each module: `flutter analyze` and the full test suite (61 tests today,
plus new ones). After module 6: `flutter clean`, release build, install over
the current build on the emulator to confirm existing data survives, and a
hand check of sale, credit, payment, purchase, receipt print, backup and
restore, owner and staff sign-in.

## Needed from you

| # | Needed | For | Blocks |
|---|---|---|---|
| 1 | Support phone / WhatsApp number | B5 | The support row (rest of module 5 proceeds without it) |
| 2 | Business name and contact to print in the privacy policy and terms | B3 / B4 | Final wording only; screens can ship with placeholders marked "draft" |
| 3 | Decision: add a third-party crash / usage service now, or on-device log only for the pilot? | B6 | Nothing; the on-device log is the default |
| 4 | Decision: keep five shop types, or reduce to those supported? | C9 | Nothing; left unchanged by default |
| 5 | Release keystore | B2 | Play Store upload only |

## Waiting — not in this build

| Item | Waiting on |
|---|---|
| B1 real login; D2 "Forgot PIN" bypass | Backend and SMS gateway |
| C3 automatic cloud backup | Backend, accounts, hosting |
| C11 paid plan | Backend, payment provider, price decision |
| B6(b) remote analytics | Service account, consent wording |
| C7 invite a neighbour | Store listing URL |
| O2 admin tools | Backend |
| B7, B8, legal review | Owner and counsel |
| O5, O6 field checks | Second device, real phone, printer |

## After this build (P2, for a later approval)

Password-protected backup file · evening summary notification · owner's
history of edits and deletions.

## Dependency map

```
D1 ─┐
D6 ─┤
D7 ─┼─► C1+C2 quick entry ─► D4+D5 staff view ─┐
    │                                           ├─► C8 packaging ─► pilot build
    └─► C4, B6(a), B5*, B3/B4* ─────────────────┘
                         * needs owner input for final content

backend ─► B1 login ─► C3 cloud backup ─► C11 paid plan ─► public launch
                 └──► closes D2
```

## Risks of this plan

| Risk | Mitigation |
|---|---|
| Quick entry built before shopkeepers confirm they want it | It is a day or two of work and the audit's strongest finding; the itemised flow is untouched, so nothing is lost if it goes unused |
| Item-less sales make stock and "top items" reports incomplete | The report says so; stock is simply not affected |
| Draft legal text shipped as final | Marked as draft in the app until reviewed |
| Scope creep | Anything not listed above needs a new approval |
