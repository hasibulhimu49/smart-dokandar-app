# Risks & Devil's Advocate Review

Phase 10 · 2 December 2026

Written from the position of a sceptical investor. The purpose is to find the
reasons this could fail while they are still cheap to address.

## The case against

**"This is TallyKhata, six years late, without the money."**
The leading app is free, works offline, sends SMS itself, takes QR payments
through a licensed wallet and offers loans. This product has a ledger. Why
would a shopkeeper choose it?

**"Nobody has asked a shopkeeper."**
Screens came from design files. Every statement about what users want is a
guess. The app requires products before a credit sale, which suggests it was
designed from a point-of-sale idea rather than from watching a baki khata
being written.

**"There is no business model."**
No price, no payment mechanism, no server to deliver a paid feature, and
arithmetic (FINANCIAL_FEASIBILITY.md) showing that subscriptions would need
tens of thousands of active shops to pay even a tiny team.

**"The regional precedent is discouraging."**
Indian ledger apps reached enormous scale for free and still struggled to earn
([The Morning Context](https://themorningcontext.com/internet/khatabook-cant-lend-enough-to-justify-its-valuation)).
Their answer was lending and payments, which need licences and capital.

**"The moat is zero."**
Flutter and SQLite. Any feature here can be copied by a competitor in a sprint.

**"Half the product does not exist."**
No backend, no real login, no support, no analytics, no legal documents. What
exists is the easy half.

## Risk register

| # | Risk | Likelihood | Impact | Early warning |
|---|---|---|---|---|
| 1 | Shopkeepers try it and return to paper within weeks | High | Fatal | Entries per shop falling after week 1 |
| 2 | No reason to choose it over a free incumbent | High | Fatal | "I already have TallyKhata" in interviews |
| 3 | Nobody pays | High | Fatal for the subscription model | Pre-sale offer gets no takers |
| 4 | Acquisition cost exceeds lifetime value | High | Severe | Cost per retained shop above ৳500 |
| 5 | A user loses a ledger (phone lost, no backup) | Medium | Severe for reputation | Any such report |
| 6 | Backend is never finished; app stays a demo | Medium | Severe | Login still demo at day 60 |
| 7 | A wallet company adds a ledger to its merchant app | Medium | Severe | Product announcements |
| 8 | Data-protection duties once cloud backup exists | Medium | Moderate | Enforcement date (reported around May 2027) |
| 9 | A calculation bug damages trust | Low (61 automated tests) | Severe | Support reports |
| 10 | Name conflict with an existing app or mark | Unknown | Moderate | Trademark and store search |
| 11 | Dependence on one or two people | High | Severe | No one else can build or support it |

## Pre-mortem: it launched and failed after twelve months. Why?

### 1. It never became a habit
Shops installed it during a visit, entered a few sales, then stopped because
itemising each sale at a busy counter was slower than the notebook. Once cash
sales were skipped the dashboard was wrong, so they stopped trusting it.

*Reduce it:* add a two-field credit entry and a daily cash total before
anything else; measure entries per day from the first pilot shop; do not grow
until day-30 retention is acceptable.

### 2. It was the same as the free app everyone already knew
There was no sentence that explained why to switch, and the field person could
not answer "why not TallyKhata?".

*Reduce it:* decide the difference before launch and test the sentence on
twenty shopkeepers. If privacy and staff access do not land, choose a single
trade or a partner channel. Do not try to win a feature race against funded
competitors.

### 3. It earned nothing
A paid plan arrived late, converted 1–2%, and collecting ৳99 a month cost
nearly as much effort as it brought in.

*Reduce it:* pre-sell the paid plan in the pilot; in parallel pursue one B2B
partner; treat consumer subscription as unproven until someone has paid.

### 4. A handful of lost ledgers poisoned the bazaar
Phones broke, there was no backup, and the story "that app lost my baki"
travelled faster than any advertisement.

*Reduce it:* until cloud backup exists, prompt for a backup file weekly and
make the field person set it up; make automatic backup the first backend
feature; verify Android device backup really restores.

### 5. The team ran out of time and money before learning anything
Months went on backend, iOS, more features and polish, with launch always a
few weeks away. By the time real users arrived there was no budget left to
respond to what they said.

*Reduce it:* put the current build in front of real shops this month. Fix a
90-day budget and the three decision points in GO_TO_MARKET_STRATEGY.md, and
honour them.

## Weak assumptions to test first

| Assumption | Cheapest test |
|---|---|
| Shopkeepers want more than a credit ledger | Observe what they record in week 2 |
| They will itemise sales | Count itemised versus skipped sales |
| Privacy from finance companies matters to them | Ask users and ex-users of TallyKhata why they stayed or left |
| Staff access is valued | Count shops that create a staff PIN unprompted |
| Some will pay for safety of data | Pre-sell |
| A partner will pay for distribution | Five meetings |

## What would change the outlook

- Day-30 retention above 30% in a pilot of 50+ shops.
- Five or more shops paying real money.
- One signed partner bringing retailers.
- A niche trade where shops say "the other apps don't do this".

Any one of these is a reason to continue; two make a business case.
