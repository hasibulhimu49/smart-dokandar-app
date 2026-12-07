# Product Overview — স্মার্ট দোকানদার

Phase 1 of the pre-production audit · 2 December 2026

How to read this audit: statements are marked **Fact** (seen in the app or a
cited source), **Assumption** (reasonable but unverified) or **Hypothesis**
(needs testing with real shopkeepers). No user research has been done for this
product, so most statements about customer behaviour are hypotheses.

## What the product is

**Fact.** An Android app, in Bangla, that replaces a small shop's paper ledger
(হালখাতা / বাকির খাতা). It records sales, purchases, customer credit (বাকি),
supplier debt, stock, expenses and cash, and shows the day's position. All
data is stored on the phone. It works with no internet.

## The problem

**Hypothesis (widely reported, not verified by us).** Small shopkeepers sell
on credit to neighbours and buy on credit from wholesalers, and track both in
paper notebooks or memory. This leads to:

- forgotten or disputed credit, and awkward collection;
- no idea of real profit, because sales, purchases and expenses are never added up;
- stock running out unnoticed;
- cash in the drawer that does not match what was sold.

**Why it exists.** Credit is how neighbourhood retail works; formal accounting
tools assume training, a computer and itemised invoices. The 2024 Economic
Census counted about 11.7 million economic units, most of them micro or
cottage scale, and only about one in twelve has a tax number
([The Daily Star](https://www.thedailystar.net/business/economy/news/over-90-economic-units-have-no-tin-4250251)).

## Who has the problem

| Segment | Fit with the app as built |
|---|---|
| Grocery / general store (মুদি দোকান) | Best fit: credit customers, a wholesaler, a few dozen fast items |
| Pharmacy, clothing, electronics, mobile shop | Partial: the app offers these shop types but has no batch/expiry, size/colour or serial-number handling |
| Tea stall, street vendor | Weak: too many tiny cash sales to type in |
| Wholesaler / distributor | Weak: needs invoices, many staff, larger volumes |

## How it is solved today

1. **Paper khata** — free, instant, familiar. The real incumbent.
2. **Free ledger apps**, mainly TallyKhata (see COMPETITOR_ANALYSIS.md).
3. **Memory and trust.**
4. **POS / accounting software** for bigger shops.

## Value the app provides

| Value | Delivered by | Strength |
|---|---|---|
| Know who owes what, and remind them | Customer ledger, reminders by SMS / WhatsApp | Strong, but the reminder uses the shopkeeper's own SMS balance |
| Know today's sales, cash and profit | Dashboard, money screen, report | Strong |
| Know what to pay suppliers | Supplier ledger | Strong |
| Avoid running out of stock | Stock list, low-stock alerts | Useful only if every sale is itemised |
| Look professional | Receipt by text, PDF or print | Moderate |
| Let a helper sell without seeing everything | Staff PINs and permissions | Uncommon at this level; value unproven |
| Keep data private and available offline | On-device storage, PIN lock, backup file | Strong on privacy, weak on safety (a lost phone loses data unless a file was saved) |

## Features

**Core:** sale (cash or credit), customer ledger and payments, purchase,
supplier ledger and payments, stock, expenses, dashboard, transaction history
with receipt.

**Secondary:** business report, cash reconciliation, low-stock and overdue
alerts, reminders, receipt settings, print/PDF, staff and permissions, PIN
lock, backup file, help.

## User roles

| Role | In the app |
|---|---|
| Owner | Everything |
| Staff | Signs in with own PIN on the same phone; limited by six permissions |
| Shop's customer / supplier | Not a user. Receives a text or receipt at most |
| Company admin / support | **Does not exist.** There is no backend, admin panel or support tool |

## Customer journey as built

Install → mobile number → demo OTP (fixed code) → shop details (optional sample
data) → dashboard → add products → add customers → record sales / credit →
collect payments → see report → (optionally) set PIN, add staff, save backup.

## Observations that matter for the business

1. **Fact.** A sale requires choosing products from the stock list. A
   shopkeeper who only wants to write "Rahim, ৳200 baki" must first create a
   product. **Hypothesis:** this is the single biggest activation risk; the
   leading competitor's core action is a two-field credit entry.
2. **Fact.** There is no server. The company cannot see how many people use the
   app, cannot restore a lost ledger, cannot charge money and cannot send a
   message. Every business function beyond "the app runs" is still to be built.
3. **Fact.** Login is a demo. It adds a step and protects nothing.
4. **Fact.** No analytics or crash reporting. After launch there would be no
   way to know whether anyone keeps using it.
5. **Fact.** The product has had no contact with a real shopkeeper.
