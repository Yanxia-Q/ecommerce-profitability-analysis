# Project Overview

A summary of the three business questions, how they were answered and what was found.
Each question has its own detailed document with the full method, results and limitations:
[Q1](q1_discount_analysis.md) · [Q2](q2_revenue_vs_profit_analysis.md) · [Q3](q3_loyalty_discount_analysis.md)

**Dashboard:** [interactive Looker Studio report](https://datastudio.google.com/reporting/9aaf5071-212e-479f-a2c8-2cddaaa794ee), one page per question.

---

## The business problem
Online retailers can grow sales quickly with discounts, wide product ranges and loyalty programmes, but each of these can quietly reduce profit. This project asks one overall question: **"We're selling a lot. Are we actually making money on it?"**, looking at three places where profit can leak:

| Question | Where profit might leak |
|---|---|
| **Q1 — Discount vs. profitability** | **How deep** the business discounts |
| **Q2 — Revenue vs. true profitability** | **What** the business sells (categories and brands) |
| **Q3 — Loyalty and discount dependency** | **Who** the business sells to (its most frequent customers) |

---

## How profit is measured
The analysis uses **contribution margin (CM)**: what is left from each sale after paying for the product and its shipping.

| Step | Example (one item, 20% discount) |
|---|---:|
| List price | $100 |
| − Discount (20%) | −$20 |
| **= Net revenue** | **$80** |
| − Product cost | −$50 |
| **= Gross profit** | **$30** |
| − Shipping cost | −$8 |
| **= Contribution margin** | **$22** (27.5% of net revenue) |
| − Fixed costs (rent, salaries, marketing) | not in the data |
| = Net profit | cannot be calculated |

```
net_revenue         = gross_sales − discount_amount
contribution_margin = gross_sales − discount_amount − product_cost − shipping_cost
```

**Key decisions that apply to all three questions:**
- **Tax is excluded.** The dataset's own `profit` column adds tax to sales and never subtracts it, which overstates profit, so it is not used.
- **Shipping is treated as a cost paid by the business** (conservative: if customers pay it, CM is slightly understated).
- **Only completed orders are included.** Cancelled and returned orders generated no real profit, and pending orders not yet.
- **Amounts are treated as USD.** The data labels orders in 7 currencies but never converts them; USD is the most common label.
- **`order_items` is the source of truth** for sales, discounts and costs (one row = one product in an order).

---

## Findings at a glance

### Q1 — At what discount level does extra volume stop paying for the lower margin?
- **No discount level earns as much profit per purchase as full price** (USD 214 per purchase).
- Discounts of 20–30% partly offset the loss (customers buy 26% more units per purchase).
- At **40–50%**, profit per purchase is about **90% lower** than at full price; at **50–60%** every purchase **loses money**.
- **Recommendation:** keep discounts below 40%.

### Q2 — Which categories and brands sell a lot but keep little profit?
- **No category loses money**, but the four largest (Electronics, Jewelry, Home Appliances, Automotive) generate **57% of revenue and only 49% of CM**.
- **The cause is product cost, not discounts:** discount rates are 19–20% everywhere, while product cost takes 66–75% of revenue in the big four.
- **13 brands** clearly underperform their own category; Castrol, Gerber and Hasbro under every threshold tested.
- **Recommendation:** focus first on supplier costs in the big four (1 point of product cost ≈ USD 0.79M of CM over 2021–2025), then on the flagged brands (≈ USD 0.66M).

### Q3 — Have loyal customers become dependent on discounts?
- **Loyal customers are not more discount-dependent than anyone else.** All loyalty tiers have the same heavy-discount share, discount rate, coupon use and timing.
- **But almost nobody buys at full price:** 99% of sales carry a discount, and deep discounts are concentrated in sale months (November, December, July).
- High-tier customers (7+ orders) are **17.5% of customers but 30% of CM**.
- **Recommendation:** treat discount dependency as a business-wide pricing issue; test reducing always-on discounts, cap sale discounts at 40%, and reward loyal customers with non-price benefits.

---

## How the three answers connect
1. **Discounts are everywhere (Q3), and deep discounts destroy profit (Q1).** Almost every sale is discounted, and the 40%+ discounts that earn ~90% less are concentrated in the November–December sales. Capping sale discounts at 40% is the most direct margin protection.
2. **The biggest margin gap is not caused by discounts (Q2).** The largest categories keep less profit because of what they cost to buy, so supplier negotiations matter as much as pricing.
3. **Loyal customers are valuable, not a problem (Q3).** They generate 30% of CM and behave like everyone else, so the business does not need to buy their loyalty with extra discounts.

---

## Data issues found and how they were handled

| Issue | How it was handled |
|---|---|
| Synthetic dataset | Kept (real public data rarely includes product cost and discounts); stated openly, and patterns that look too neat are flagged as limitations |
| `profit` column counts tax as profit | Recalculated as contribution margin |
| Currencies never converted | All amounts treated as USD |
| Cancelled and returned orders carry an artificial 0% discount | Excluded (completed orders only) |
| `customer_order_count` wrong for ~38% of customers | Orders counted directly |
| `customer_type` (94% "Loyal") and `customer_segment` don't reflect loyalty | Loyalty defined by purchase frequency instead |
| Order totals in `sales_customer_analytics` differ from their lines for ~8% of orders | `order_items` used as the source of truth |
| `dataset_statistics.csv` contains errors | Not used |

---

## Overall limitations
- **Contribution margin is not net profit:** marketing, payment fees, returns handling and fixed costs are not in the data.
- **The data shows what happened, not cause and effect.** Only a controlled test (e.g. a price test) can prove how customers react to a discount change.
- **Synthetic data:** some patterns are unusually uniform (same discount rate in every category and tier, neat step changes by discount band) and likely reflect how the data was generated.
- **Thresholds are judgement calls** (e.g. 10% revenue share, 3 points below category, 7+ orders, 40% heavy discount); each one is explained and, where it matters, tested for sensitivity in the question documents.
