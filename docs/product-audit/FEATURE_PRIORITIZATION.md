# Feature Prioritization (MoSCoW)

Phase 7 · 2 December 2026

Judged for a **first release to real shopkeepers**, by one question: does this
help a shopkeeper get value in the first week and still be using the app in
the fifth? "Built" means implemented and tested in the current app.

## Implemented features

| Feature | Class | Creates customer value | Supports revenue | Supports retention | Comment |
|---|---|---|---|---|---|
| Customer credit ledger + payments | **Must** | ●●● | | ●●● | The reason the product exists |
| Dashboard (today's sales, cash, receivable, payable) | **Must** | ●●● | | ●●● | The daily reward |
| Reminders via SMS / WhatsApp | **Must** | ●●● | ● (SMS credits later) | ●● | Collects money; the clearest payoff |
| Supplier ledger + payments | **Must** | ●● | | ●● | |
| Sale entry | **Must** | ●●● | | ●● | But see "missing" below |
| Transaction history, delete with reversal | **Must** | ●● | | ●● | Mistakes must be fixable |
| Expenses | **Should** | ●● | | ● | Needed for a true profit figure |
| Stock list + low-stock alerts | **Should** | ●● | | ● | Valuable only when sales are itemised |
| Purchase entry | **Should** | ●● | | ● | |
| Backup file save / restore | **Should** (until cloud backup exists) | ●● | | ●● | Stop-gap; few will use it unprompted |
| PIN lock | **Should** | ●● | | ● | Trust |
| Receipt as text | **Should** | ● | | ● | |
| Business report (profit, top items, date ranges) | **Could** | ● | ● (paid tier) | ● | Simplify to week / month at first |
| Cash reconciliation | **Could** | ● | | ● | |
| Print / PDF receipt | **Could** | ● | ●● (paid tier) | | Natural paid feature |
| Staff PINs + permissions | **Could** | ● for some | ●● (paid tier) | ●● where used | Possible differentiator; validate demand first |
| Receipt settings | **Could** | ● | | | |
| Help topics | **Could** | ● | | ● | A support contact matters more |
| Sample data | **Could** | ● | | | Good for demos and onboarding |
| Demo OTP login | **Won't** (in this form) | 0 | | | Remove or make real |
| Five shop types | **Won't** (for now) | 0 | | | Promise only what is supported |

## Complexity that is not earning its place yet

- Six individual staff permissions (three roles would cover it).
- Custom date-range reporting.
- Shop types with no behaviour behind them.

These are cheap to keep and need no work; they just should not receive more
investment before the basics are proven.

## Missing — with business justification

Nothing here should be built until the pilot in GO_TO_MARKET_STRATEGY.md
confirms it. Each line states why it would matter.

| Missing | Class | Justification |
|---|---|---|
| **Quick credit / cash entry without products** ("দিলাম / পেলাম") | **Must** | Activation. The commonest job should take two fields. The market leader's core flow |
| **Usage analytics and crash reporting** (with a privacy notice) | **Must** | Without it retention, activation and failures are invisible; no decision in this audit can be checked |
| **Real account + automatic cloud backup + restore on a new phone** | **Must** for a public launch | Trust and retention; also the main candidate for the paid plan. Needs the backend |
| **A way to reach support** (WhatsApp link / phone number) | **Must** | Stuck users leave silently |
| **Privacy policy and terms inside the app** | **Must** | Store rules and the 2025 data protection ordinance |
| **Payment collection for the paid plan** | **Must** before charging | No revenue otherwise |
| Daily quick-total entry for cash sales ("আজ নগদ বিক্রি ৳…") | **Should** | Keeps totals right in busy shops that will not itemise |
| Evening summary notification | **Should** | Habit formation |
| "Invite a neighbouring shop" | **Should** | Cheapest acquisition channel |
| Smaller download (app bundle / per-CPU APK) | **Should** | Install rate on low-end phones |
| App-sent SMS in the shop's name | **Could** | Convenience; sellable as credits |
| Trade-specific stock (expiry dates, sizes) | **Could**, only if a niche is chosen | Differentiation and willingness to pay |
| Bangla QR / payment acceptance | **Won't** for now | Needs a licensed partner |
| Loans | **Won't** for now | Needs a lender, data history and scale |
| iOS, dark theme, landscape | **Won't** for now | No evidence the target user needs them |

## Summary

The app is **over-built on depth and under-built on the two things that decide
adoption**: a two-tap way to do the main job, and safety of the data. The
right next investment is small and specific, and should follow evidence from a
pilot rather than precede it.
