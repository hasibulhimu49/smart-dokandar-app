# Operational, Security & Legal Readiness

Phase 8 · 2 December 2026

**Not legal advice.** Legal points below come from news and law-firm
summaries, not from the gazette text. Items marked ⚖ need review by a
Bangladeshi lawyer before launch. The technical state is described in
`TECHNICAL_AUDIT.md` and `FINAL_QA_REPORT.md` in the project root.

## Production blockers

These stop a public launch.

| # | Blocker | Detail |
|---|---|---|
| 1 | **No real authentication** | OTP code is fixed. Either build real login with the backend or remove the login step for an offline-only release |
| 2 | **No release signing key** | Debug-signed builds cannot go on Google Play |
| 3 | **No privacy policy** | Required by Google Play for apps handling personal data; the app stores customer names and phone numbers. Must be reachable in the app and on the listing |
| 4 | **No terms of service** ⚖ | Needs at least: no warranty on calculations, user's responsibility for own data and backups, acceptable use |
| 5 | **No support channel** | No contact anywhere in the app |
| 6 | **No way to observe the product** | No crash reporting or usage data; failures in the field would be invisible |
| 7 | **No accountable legal entity named** ⚖ | A store listing, privacy policy and any payment collection need a registered business behind them |
| 8 | **Brand not cleared** ⚖ | "স্মার্ট দোকানদার / Smart Dokandar" has not been checked for trademark conflicts or existing apps of the same name |

## Data protection

| Topic | Current state | Assessment |
|---|---|---|
| Where data lives | Only on the user's phone; the company receives nothing | Low exposure today |
| Whose data | The shopkeeper's, plus **their customers' names, phone numbers and debts** | Third-party personal data; the customers never agreed to anything |
| PIN | Salted hash | Adequate for a 4-digit PIN |
| Backup file | Plain, unencrypted JSON the user places anywhere | Risk if shared carelessly; should be explained, and ideally encrypted with a password |
| Android device backup | Enabled; data may be copied to the user's Google account | Must be disclosed in the privacy policy |
| Network | The app makes no network calls | Good |
| Permissions | None requested | Good |

**Personal Data Protection Ordinance 2025** ⚖ — gazetted 6 November 2025 and
amended in 2026; it applies to anyone processing personal data in Bangladesh,
requires consent, limits retention, restricts transfers abroad and requires
certain categories of data to be stored inside Bangladesh. One law-firm
summary puts enforcement around May 2027
([The Daily Star](https://www.thedailystar.net/tech-startup/news/bangladeshs-personal-data-protection-ordinance-2025-key-takeaways-4015401),
[TBS](https://www.tbsnews.net/node/1281356),
[Mahbub & Co.](https://mahbub-law.com/key-highlights-of-the-personal-data-protection-ordinance-2025-for-businesses)).

What this likely means (to be confirmed by counsel):

- **Offline-only app:** the company holds no personal data, so its duties are
  probably limited. This is a real advantage of the current design.
- **Once a backend with cloud backup exists:** the company holds shop and
  customer data and takes on the ordinance's duties — consent, a stated
  purpose, security, retention limits, breach handling, a named responsible
  person, and probably hosting inside Bangladesh.
- **Analytics:** even anonymous usage data needs disclosure and probably consent.

## Authentication and authorization

| Item | State |
|---|---|
| Owner sign-in | Demo |
| Staff restriction | Enforced in the app; bypassable through "Forgot PIN" while login is a demo |
| Account recovery | None |
| Device change | Manual backup file only |

## Payments

None. If a paid plan is introduced: use a licensed collector (bKash, a payment
aggregator or Google Play billing); never store wallet or card details; issue
receipts; define a refund rule. ⚖ VAT on digital services should be checked
with an accountant.

Handling customers' money, wallets or loans directly would require Bangladesh
Bank licensing and is out of scope.

## Backup, recovery and retention

| Item | State | Needed |
|---|---|---|
| Automatic backup | Android device backup only (untested) | Verify it actually restores; build cloud backup with the backend |
| User-initiated backup | File save / restore, tested | Prompt users to do it; encrypt the file |
| Data deletion | "Erase all" in the app; uninstall removes everything | Document in the privacy policy; add account deletion once accounts exist (a Play requirement) |
| Retention | Indefinite on device | Define a policy once data is held by the company |

## Operations

| Area | State | Minimum for launch |
|---|---|---|
| Customer support | None | One WhatsApp / phone line in Bangla, staffed in shop hours; a short list of standard answers |
| Admin tools | None | With a backend: look up a shop, see backup status, disable an account |
| Release process | Manual build | Signed app bundle, version bump, staged rollout, changelog |
| Monitoring | None | Crash reports; backend uptime alerts |
| Incident handling | None | A written plan for a data-loss bug or a breach |

## Fraud and abuse

| Risk | Relevance |
|---|---|
| Staff altering or deleting entries | Reduced by permissions; an edit / delete history visible to the owner would close the gap |
| Harassing reminders to customers | Messages go from the shopkeeper's own phone today. If the company sends SMS, it needs rate limits and opt-out handling ⚖ |
| Fake accounts, OTP abuse | Arises with real login; needs request limits to control SMS cost |
| Disputes over amounts | The app is a record, not proof; say so in the terms ⚖ |

## Future improvements (not blockers)

- Encrypt the on-device database.
- Longer PIN or fingerprint unlock.
- Owner-visible audit trail of edits and deletions.
- Encrypted backup files.
- iOS build.

## Verdict

For an **offline pilot with invited shopkeepers**, the app is technically
ready once it has a privacy notice, a support contact and crash reporting.
For a **public Play Store launch**, the eight blockers above must be cleared.
