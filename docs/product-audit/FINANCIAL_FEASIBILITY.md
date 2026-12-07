# Financial & Revenue Feasibility

Phase 6 · 2 December 2026

**Read this first.** The product has no users, no price and no revenue. Every
number below is an **assumption for illustration**, chosen to be plausible and
stated so it can be replaced with real figures. None of it is financial data.
Only the unit costs marked "sourced" come from published material.

## Unit costs

| Item | Figure | Status |
|---|---|---|
| OTP / reminder SMS | About ৳0.24–0.40 each from local resellers; BTRC floor ৳0.19 between operators and aggregators | Sourced: [sms.net.bd](https://sms.net.bd/Pricing), [Automas](https://sms.automas.com.bd/) |
| Mobile-wallet payment collection | Roughly 1.85–2.1% via aggregators | Single third-party source ([PhotonPay](https://www.photonpay.com/hk/blog/article/payment-methods-in-Bangladesh)); confirm with a provider |
| Google Play billing fee | 15% on subscriptions | Assumption from Google's published policy; whether Play billing is practical for Bangladeshi shopkeepers was not confirmed |
| Cloud hosting for backup | ৳10,000–30,000 per month at pilot scale | Assumption |
| Storage per shop | A year's ledger is well under 1 MB (the test ledger with 16 entries is 12 KB) | Measured in this project |

## Cost structure (assumed, monthly)

| | Lean | Typical small team |
|---|---|---|
| Developer(s) | ৳80,000 (one, part-time founder-led) | ৳250,000 (two) |
| Support / onboarding person | ৳25,000 | ৳50,000 (two) |
| Field onboarding travel and incentives | ৳15,000 | ৳60,000 |
| Hosting, SMS, tools | ৳15,000 | ৳40,000 |
| Marketing content | ৳10,000 | ৳50,000 |
| **Total fixed** | **≈ ৳145,000** | **≈ ৳450,000** |

Variable cost per paying user is small: a few SMS and a few megabytes.

## Pricing assumption

৳99 per month (or ৳999 per year). After collection fees of roughly 10–15%,
about **৳85 net per paying shop per month**.

## Scenarios at month 12

| | Conservative | Moderate | Optimistic |
|---|---|---|---|
| Shops installed (cumulative) | 3,000 | 15,000 | 60,000 |
| Still active after 30 days | 20% | 30% | 40% |
| Monthly active shops | 600 | 4,500 | 24,000 |
| Paying share of active | 2% | 4% | 7% |
| Paying shops | 12 | 180 | 1,680 |
| **Net revenue per month** | **≈ ৳1,000** | **≈ ৳15,300** | **≈ ৳142,800** |
| Lean costs per month | ৳145,000 | ৳145,000 | ৳145,000 |
| **Monthly result (lean)** | **−৳144,000** | **−৳129,700** | **−৳2,200** |

Retention and conversion rates are guesses. No published retention figure for
Bangladeshi ledger apps was found; consumer-app experience suggests 30-day
retention of 20–40% is already good.

## Break-even

| Cost base | Paying shops needed at ৳85 net | Active shops needed at 4% paying |
|---|---|---|
| Lean, ৳145,000 | ≈ 1,700 | ≈ 42,500 |
| Small team, ৳450,000 | ≈ 5,300 | ≈ 132,000 |

For scale: a third-party tracker estimates TallyKhata, after six years and
free distribution, at about 265,000 monthly active users
([AppGoblin](https://appgoblin.info/apps/com.progoti.tallykhata); the company
claims over a million). **Subscription revenue alone would need a meaningful
fraction of the market leader's audience just to pay a small team.**

## CAC and LTV

| | Assumption | Result |
|---|---|---|
| Cost to onboard one shop in person | ৳100–200 (agent time, travel, small incentive) | |
| Share still active at 30 days | 30% | Cost per retained shop ≈ ৳330–670 |
| Share of retained who pay | 4% | Cost per **paying** shop ≈ ৳8,000–17,000 |
| Paying lifetime | 18 months × ৳85 | LTV per paying shop ≈ ৳1,500 |

**On these assumptions LTV is far below CAC** — by a factor of five to ten.
The model only works if at least two of these change a lot:

- acquisition becomes nearly free (referrals, a partner's sales force);
- conversion rises well above 4% (a sharper paid promise, or a paying niche);
- revenue per shop rises (higher-value trade, finance referral income);
- someone else pays (B2B).

## What a B2B deal changes (illustrative)

One distributor or MFI paying ৳30 per active retailer per month for 5,000
retailers is ৳150,000 a month — the whole lean cost base — with acquisition
done by the partner's own staff. This is an assumption with no partner behind
it yet, but it shows why the B2B route deserves a serious test.

## Profitability risks

1. Conversion to paid may be near zero while a free alternative exists.
2. Field acquisition does not get cheaper with scale.
3. Collecting ৳99 a month from people without cards has friction and fees.
4. Support load grows with every user, paying or not.
5. A backend adds fixed cost before it adds revenue.

## Conclusion

On present evidence the consumer subscription model **does not pay for itself**
at any scale a new entrant is likely to reach in its first year. That does not
make the product worthless; it means money should not be spent on scaling
until (a) retention is measured with real shops and (b) either a paying niche
or a paying partner is found. A pilot answering those two questions can be run
for well under one month of the "small team" cost base.
