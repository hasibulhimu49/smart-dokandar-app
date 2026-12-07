# User Experience & Customer Journey Audit

Phase 5 · 2 December 2026

Based on using every screen of the release build on an emulator. **No real
shopkeeper has used the app**, so findings about confusion or abandonment are
expert judgement, not observation.

## Stage by stage

| Stage | What happens now | Assessment | Risk of losing the user |
|---|---|---|---|
| **Awareness** | Nothing. No brand, listing, page or video | Missing | — |
| **Acquisition** | Not on the Play Store. APK is 61.8 MB (three CPU types in one file) | Missing; size matters on cheap phones and data packs | High |
| **Registration** | Mobile number → OTP. The code is fixed and shown on screen | A step that gives the user nothing. Honest, but looks unfinished | Medium |
| **Shop setup** | Name, owner, shop type, optional address, optional sample data | Short and clear. Sample data is a good idea | Low |
| **Activation** (first useful entry) | To record a credit sale: add a product (name, unit, price) → add a customer → new sale → pick customer → pick product → quantity → paid amount → save | **Too long for the most common job.** "Rahim took ৳200 on credit" needs a product to exist | **High** |
| **Engagement** | Dashboard shows today's sales, cash, receivable, payable, alerts | Clear, attractive, motivating | Low |
| **Daily use at the counter** | Each sale is itemised | Realistic for a few credit sales a day; unrealistic for every cash sale in a busy shop. If cash sales are skipped, the cash, profit and stock figures become wrong and the dashboard loses its meaning | **High, over weeks** |
| **Collecting credit** | Customer ledger → payment; reminder opens SMS or WhatsApp with text ready | Good. Sending costs the shopkeeper's own SMS | Low |
| **Conversion (paying)** | Not possible | Missing | — |
| **Retention** | No notifications, no backup reminder, no "close the day" habit | Nothing pulls the user back | High |
| **Recovery after phone loss** | Only if a backup file was saved by hand and kept elsewhere | Most users will not do this. One lost ledger is a lost customer and a bad story in the bazaar | **High** |
| **Support** | Seven help topics in the app. No phone number, WhatsApp link or contact | Missing | Medium |
| **Referral** | No share button, no incentive | Missing | — |

## What works well

- Bangla throughout, including numbers and system dialogs.
- Large touch targets and readable contrast; tested at 2× text size.
- Every list has an empty state that says what to do next.
- Destructive actions ask first; errors are explained in plain words.
- Nothing pretends: demo login is labelled; backup limits are stated.
- The dashboard answers "how did today go?" in one glance.

## Problems, in order of business impact

| # | Problem | Why it matters | Suggested test before building anything |
|---|---|---|---|
| 1 | Credit cannot be recorded without products | Blocks the first "aha" for baki-only shops | Watch 10 shopkeepers try to record their first credit sale |
| 2 | Itemising every cash sale is too slow for busy counters | Totals drift; trust in the numbers collapses | Ask how many sales a day; time ten entries |
| 3 | A lost phone loses the ledger | Trust and word of mouth | Ask "what happens to your khata if your phone breaks?" |
| 4 | Login step with no purpose | First impression | Remove it or make it real |
| 5 | No way to reach a human | Stuck users leave silently | Add a WhatsApp support link |
| 6 | Nothing brings the user back each evening | Habit never forms | Test a nightly summary prompt |
| 7 | Many shop types offered, one stock model | Pharmacy and clothing shops will find gaps quickly | Offer only what is supported |
| 8 | A staff member sees buttons that lead to a "no permission" page | Minor confusion | — |

## Unnecessary or premature for a first release

- Business report with custom date ranges (a weekly and monthly figure is enough at first).
- Receipt settings screen.
- Six separate staff permissions (three roles would do).
- Five shop types.

None of these are harmful; they are simply not what decides whether a
shopkeeper stays.

## The ideal journey for this business

| Stage | Target experience | Measure |
|---|---|---|
| Awareness | A neighbour, wholesaler or field agent shows the app in the shop | Shops approached |
| Acquisition | Installed on the spot (small download) | Installs per visit |
| Registration | Shop name only; number optional until backup is switched on | Completion rate |
| **Activation** | First credit entry within two minutes of installing | % with a credit entry on day 0 |
| Engagement | Three or more entries a day; evening summary viewed | Entries per day; days active per week |
| Retention | Still entering after 30 days | Day-30 retention |
| Conversion | Prompted to protect the khata once it holds real value (for example ৳5,000 of recorded credit) | % switching on paid backup |
| Referral | "Share with a neighbouring shop" with a free month for both | Invites sent and accepted |

The app cannot currently measure any of these, because it has no analytics.
