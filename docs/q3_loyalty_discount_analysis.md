# E-commerce Profitability Analysis — Q3 Notes

## 1. Question 3
**Original question:** Do high-tier loyalty customers buy full-price items, or have they become dependent on heavy discount cycles?

**In plain words:** Do our most frequent customers keep buying when prices are normal, or do they mostly buy when there is a big discount or a sale?

**Why the business cares:** loyal customers are usually a company's most valuable group, because they keep coming back. But if they only come back for discounts, the business has trained its best customers to wait for sales. Every purchase then earns less profit, and stopping the discounts could mean losing them. Q3 checks whether that has happened.

---

## 2. Metrics

*A "line" = one product in an order (one row in `order_items`).*

| Metric | How it's calculated | Source table | Columns needed |
|---|---|---|---|
| Completed orders per customer | COUNT(DISTINCT order_id) per customer, completed orders only | sales_customer_analytics | customer_id, order_id, order_status |
| Loyalty tier | Customers grouped by completed orders: 1–2 / 3–4 / 5–6 / 7+ | calculated in SQL | (as above) |
| Full-price share | Lines with 0% discount ÷ all lines of the tier | order_items | discount_percentage |
| Heavy-discount share | Lines with a discount of 40% or more ÷ all lines of the tier | order_items | discount_percentage |
| Discount rate | SUM(discount_amount) ÷ SUM(gross_sales) | order_items | discount_amount, gross_sales |
| CM % | SUM(gross_sales − discount_amount − product_cost − shipping_cost) ÷ SUM(gross_sales − discount_amount) | order_items | gross_sales, discount_amount, product_cost, shipping_cost |
| Coupon share | Orders with a coupon code ÷ all orders of the tier | sales_customer_analytics | coupon_code |
| Share of orders in sale months | Orders placed in July, November or December ÷ all orders of the tier | sales_customer_analytics | order_date |

**Full-price share and heavy-discount share** measure *how often* customers buy at a given discount level (penetration). **Discount rate** measures *how much* is given away on average (depth). Dependency would show up in both.

---

## 3. Method decisions

### 3.1 Profit definition: tax and shipping
Same as Q1 and Q2: the dataset's `profit` column counts tax as profit, so it is not used. Shipping is treated as a cost absorbed by the business (conservative assumption).

```
net_revenue         = gross_sales − discount_amount
contribution_margin = gross_sales − discount_amount − product_cost − shipping_cost
```

### 3.2 Loyalty = purchase frequency
- **Loyalty is measured by how often a customer buys** (number of completed orders), not by how much they spend. Spend (CLV) grows with discount-driven buying, so using it would make Q3 circular: big discount buyers would automatically become "high-tier".
- **`customer_segment` is not used:** VIP, Premium, Consumer and Business customers have almost identical loyalty points and CLV, so the segment does not reflect loyalty.
- **`customer_type` is not used:** 94% of orders are labelled "Loyal", so it cannot separate customers.
- **`customer_order_count` is not used:** it does not match the actual number of orders for ~38% of customers (e.g. CUST-000007: 4 orders, column says 6). Orders are counted directly instead.

### 3.3 Definitions of the vague terms

| Term | Definition | Why |
|---|---|---|
| **High-tier loyalty customer** | 7 or more completed orders | The 90th percentile is 7 orders, so 7+ is roughly the top 18% of customers (4,343 customers): clearly more frequent than a typical customer (median 4 orders), and still a large group. |
| **Full price** | 0% discount on the line | The plain meaning of full price. |
| **Heavy discount** | 40% or more | In Q1, profit per purchase collapses above 40% (about 90% lower than at full price), so this is where a discount becomes a real problem for the business. Sensitivity: 30% or more. |
| **Discount cycle (sale months)** | July, November and December | There is no promotion calendar in the data, so sale periods are identified from the data: these are the months where the discount rate is above 20% (vs about 12% in a normal month). |
| **Dependent on discounts** | A tier buys at full price less often, uses heavy discounts more often, pays a higher discount rate or buys more in sale months **than the other tiers** | Dependency is relative: it only makes sense compared with other customers. |

### 3.4 Completed orders only
Same rule as Q1 and Q2: only `Completed` orders count, both for the number of orders per customer and for the discount analysis. Cancelled and returned lines also carry an artificial 0% discount in this dataset (found in Q1), which would distort the full-price share.

### 3.5 Tier sizes
The smallest tier (1–2 orders) has 3,946 customers and 19,153 lines, so every tier is large enough to be reliable.

### 3.6 Currency
Amounts are treated as **USD** (7 currency labels in the data, never converted; USD is the most common).

---

## 4. Analysis steps (SQL files on GitHub)

| File | What it does | Result |
|---|---|---|
| q3_01_customer_tiers | Completed orders per customer; four loyalty tiers | 24,748 customers; high tier (7+ orders) = 4,343 customers (17.5%) |
| q3_02_tier_discount_behaviour | Full-price share, heavy-discount share, discount rate, CM %, shares and coupon use by tier | All tiers behave almost identically |
| q3_03_discount_cycles | Discount depth by month; share of each tier's orders in sale months | Clear sale months exist, but all tiers use them equally |

---

## 5. Results

### 5.1 Customers by loyalty tier

| Loyalty tier | Customers | Share of customers | Share of revenue | Share of CM | CM per customer (USD) |
|---|---:|---:|---:|---:|---:|
| 1–2 orders | 3,946 | 15.9% | 5.8% | 5.8% | 692 |
| 3–4 orders | 8,853 | 35.8% | 27.6% | 27.6% | 1,479 |
| 5–6 orders | 7,606 | 30.7% | 36.3% | 36.4% | 2,268 |
| **7+ orders (high tier)** | **4,343** | **17.5%** | **30.3%** | **30.3%** | **3,313** |

### 5.2 Discount behaviour by tier

| Loyalty tier | Full price (0%) | Heavy discount (40%+) | 30%+ (sensitivity) | Discount rate | CM % | Coupon use (orders) | Orders in sale months |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1–2 orders | 0.8% | 7.5% | 14.4% | 19.8% | 33.9% | 20.0% | 32.2% |
| 3–4 orders | 1.1% | 7.3% | 14.0% | 19.3% | 34.1% | 20.1% | 31.6% |
| 5–6 orders | 1.1% | 7.4% | 14.0% | 19.3% | 34.2% | 20.0% | 31.7% |
| **7+ orders (high tier)** | **1.1%** | **7.3%** | **14.0%** | **19.3%** | **34.2%** | **19.9%** | **31.8%** |

### 5.3 Discount cycles by month (all customers, all years combined)

| Month | Discount rate | Lines with 40%+ discount |
|---|---:|---:|
| January–June, August, October (normal months) | about 11.7–11.9% | about 0.5–0.6% |
| September | 16.4% | 0.5% |
| July | 23.9% | 4.8% |
| November | 32.4% | 27.4% |
| December | 32.2% | 27.0% |

The three sale months (July, November, December) account for **95% of all heavy-discount lines**. In these months, 30.5% of the list price is given away, vs 12.3% in the other nine months.

---

## 6. Findings
- **High-tier customers do not buy at full price, but nobody does.** Only about 1% of lines are sold at full price, in every tier. Almost every sale (99%) carries a discount, so "buying full price" is not a realistic behaviour in this business for any customer group.
- **High-tier customers are not more dependent on discounts than other customers.** Their heavy-discount share (7.3%), discount rate (19.3%), coupon use (20%) and share of orders in sale months (32%) are the same as every other tier. Their CM % (34.2%) is even marginally the highest.
- **Discount cycles are real, but they are a business-wide pattern.** November and December (and to a lesser extent July) are deep-sale months that concentrate 95% of heavy-discount lines. All tiers place about 32% of their orders in these months.
- **High-tier customers are the most valuable group.** They are 17.5% of customers but generate 30.3% of contribution margin; each earns USD 3,313 of CM over the period, almost five times a 1–2 order customer (USD 692).
- **Answer to Q3:** the risk the question describes (loyal customers trained to wait for discounts) does not show up as a *loyalty* problem. Instead, the whole business is discount-dependent: almost every sale is discounted, and the deepest discounts are concentrated in recurring sale periods.

---

## 7. Possible actions for the business

### Recommendation
**Treat discount dependency as a business-wide pricing issue, not a loyalty issue.** High-tier customers behave like everyone else, so there is no need to give them extra discounts to keep them. The bigger question is whether the business needs to discount 99% of its sales at all.

- **Test reducing always-on discounts.** Run a controlled test (e.g. a share of customers or products without the standard discount) to measure how much volume is really lost. This is the only way to know whether customers depend on discounts, because the data contains almost no full-price sales to compare with.
- **Review the November–December sale events.** They concentrate 95% of the 40%+ discounts, and Q1 showed that discounts above 40% earn about 90% less profit per purchase (and above 50% lose money). Capping sale discounts at 40% would protect margin where it is most exposed.
- **Reward high-tier customers with non-price benefits** (e.g. free shipping, early access to sales, service perks) rather than deeper discounts. They already generate 30% of contribution margin; the aim is to keep them without lowering margin further.

---

## 8. Limitations (Q3)
1. **Frequency depends on how long someone has been a customer.** High-tier customers joined earlier on average (83% made their first completed order in 2021, vs 30% of the 1–2 order tier). Some low-tier customers may simply be new rather than less loyal.
2. **No full-price baseline:** with only ~1% of lines at full price, the data cannot show how customers would behave without discounts. Only a price test can answer that.
3. **Sale months are inferred from the data,** not from a promotion calendar. The analysis uses calendar months, so shorter events (e.g. a single weekend sale) are not visible on their own.
4. **Synthetic data:** the almost identical behaviour across tiers (and across categories in Q2) likely reflects how the data was generated, rather than real customer behaviour. Real customers usually show more variation between groups.
5. **Coupon use is measured per order,** and the data doesn't say how big each coupon's discount was.
6. Contribution margin is not net profit (payment fees, returns handling, marketing and fixed costs are not included), and amounts are treated as USD.
