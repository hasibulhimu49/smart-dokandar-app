# Business Model Analysis

Phase 2 · 2 December 2026

**Starting point (fact):** no business model has been defined. The app has no
price, no payment mechanism, no server and no company-side tools. Everything
below is a proposal to be tested, not a description of something that exists.

## Business Model Canvas

| Block | Today | Realistic option |
|---|---|---|
| **Customer segments** | "Any small shop" | Start narrow: grocery / general stores with credit customers and at least one helper, in one district |
| **Value proposition** | Offline Bangla ledger with stock, reports, staff PINs | "Your khata, safe and private: know your baki, cash and profit every night, and let your helper sell without seeing your accounts" |
| **Channels** | None | In-person onboarding in bazaars; wholesalers and distributor sales reps; Bangla video on Facebook / YouTube; Play Store |
| **Customer relationships** | None; no support channel | WhatsApp / phone support in Bangla; a field person per market early on |
| **Revenue streams** | None | See below |
| **Key resources** | The app, its design, the code | Plus: backend, a support person, a field person, a brand shopkeepers trust |
| **Key activities** | Development | Onboarding, support, measuring retention, backend operation |
| **Key partners** | None | SMS gateway; payment collector (bKash / aggregator); later a bank or MFI; wholesalers as channel |
| **Cost structure** | Developer time | People (largest), SMS, hosting, store fees, field onboarding |

## Monetization options, judged honestly

| Model | Suitable? | Reasoning |
|---|---|---|
| **Freemium subscription** | **Most plausible first model** | Free: the full ledger on one phone. Paid: automatic cloud backup, restore on a new phone, staff access, PDF / print, reports export. Hishabee, HishabPati and sManager all use free + paid. Risk: very low conversion among micro shops |
| **One-time payment** | Weak | Familiar to shopkeepers, but the valuable paid features (backup, SMS) have running costs. Could work as a yearly pass rather than a true one-off |
| **Advertising** | Not suitable | Clutters a work tool, damages trust around money, and earns little at this scale |
| **Transaction fees on payments** | Not feasible directly | Handling payments requires a Bangladesh Bank licence (TallyPay holds one). Only possible as a referral partner of a licensed provider |
| **Commission on lending / inventory finance** | Later, via a partner | This is where regional competitors earn. Needs a bank or MFI partner, a history of ledger data and scale. Not a year-one model |
| **SMS credits** | Small add-on | Sell bundles of reminder SMS sent in the shop's name. Cost about ৳0.24–0.40 per SMS at retail bulk rates ([sms.net.bd](https://sms.net.bd/Pricing)); modest margin, real convenience |
| **B2B / white-label licence** | Worth exploring early | A wholesaler, FMCG distributor, MFI or bank pays so that its retailers use a branded ledger. One contract can outweigh thousands of consumer subscriptions. Needs a sales effort, not an app change |
| **Data sales** | Not recommended | Selling shop data destroys the privacy position and now carries legal risk under the 2025 data protection ordinance |

## Recommended starting hypothesis

1. Free core ledger, forever, on one phone.
2. One paid plan ("নিরাপদ খাতা") whose main promise is **your khata is never
   lost**: automatic backup, restore on a new phone, staff access, PDF / print.
3. Price to test: ৳99 per month or ৳999 per year (assumption; competitors'
   current prices were not found).
4. In parallel, hold five conversations with wholesalers / distributors / MFIs
   about a white-label version.

## What this model depends on

| Assumption | Why it is risky |
|---|---|
| Shopkeepers will pay for backup | Many have never lost a ledger; TallyKhata keeps data in an account for free |
| A free offline app can be told apart from TallyKhata | The differences are subtle to a busy shopkeeper |
| Users can be acquired cheaply | Field onboarding costs real money per shop |
| Payment can be collected | Card use is low; needs bKash or carrier billing, each with fees and integration work |

**Conclusion.** A subscription model is plausible but unproven, and on its own
it is unlikely to cover costs at realistic scale (see
FINANCIAL_FEASIBILITY.md). The B2B route deserves equal attention.
