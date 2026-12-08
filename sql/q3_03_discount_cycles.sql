-- Purpose: check whether there are "discount cycles" (recurring sale periods), and whether high-tier customers
--          concentrate their buying in those periods more than other customers.
-- Why: Q3 asks whether loyal customers depend on "heavy discount cycles". The dataset has no promotion calendar,
--      so sale periods are identified from the data itself: months where discounts are much deeper than usual.
-- Method: Step 1: discount rate and share of heavy-discount lines (40%+) by calendar month, all years combined.
--         Step 2: share of each tier's orders placed in the sale months found in Step 1.
-- Outcome: Clear discount cycles exist. In a normal month about 12% of the list price is given away and
--          only ~0.5% of lines carry a 40%+ discount. In November and December it is about 32%, and ~27% of lines
--          carry a 40%+ discount; July (24%) and, to a lesser extent, September (16%) are also deeper.
--          Sale months (July, November, December) account for 95% of all heavy-discount (40%+) lines.
--          But every loyalty tier places about 32% of its orders in these sale months (31.6% to 32.2%):
--          high-tier customers do not wait for sale periods more than other customers.
-- Note: a "line" = one product in an order (one row in order_items). Completed orders only.
--       order_date is assumed to be loaded as a DATE column in BigQuery.


-- Step 1: discount depth by calendar month (all years combined)
SELECT
  EXTRACT(MONTH FROM o.order_date) AS order_month
  ,COUNT(*) AS lines
  ,ROUND(SUM(i.discount_amount) / SUM(i.gross_sales), 4) AS discount_rate
  ,ROUND(COUNTIF(i.discount_percentage >= 0.4) / COUNT(*), 4) AS heavy_share_40
FROM `analytics-reboot.ecommerce.order_items` AS i
JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
  ON i.order_id = o.order_id
WHERE o.order_status = 'Completed'
GROUP BY order_month
ORDER BY order_month;

-- Result:
-- order_month  lines   discount_rate  heavy_share_40
--  1           22,966  0.1178         0.0050
--  2           18,926  0.1177         0.0050
--  3           25,668  0.1181         0.0057
--  4           23,944  0.1173         0.0064
--  5           24,160  0.1185         0.0062
--  6           25,777  0.1169         0.0055
--  7           24,320  0.2388         0.0483   <- summer sale
--  8           28,355  0.1173         0.0048
--  9           25,663  0.1639         0.0050
-- 10           27,563  0.1173         0.0051
-- 11           38,178  0.3243         0.2742   <- November sale (e.g. Black Friday)
-- 12           41,508  0.3222         0.2696   <- December sale
-- Sale months used in Step 2: July, November, December (discount rate above 20%).
-- In these three months, 30.5% of the list price is given away, vs 12.3% in the other nine months.


-- Step 2: share of each tier's orders placed in sale months
WITH customer_orders AS (
  SELECT
    customer_id
    ,COUNT(DISTINCT order_id) AS completed_orders
  FROM `analytics-reboot.ecommerce.sales_customer_analytics`
  WHERE order_status = 'Completed'
  GROUP BY customer_id
),

customer_tiers AS (
  SELECT
    customer_id
    ,CASE
       WHEN completed_orders <= 2 THEN '1: 1-2 orders'
       WHEN completed_orders <= 4 THEN '2: 3-4 orders'
       WHEN completed_orders <= 6 THEN '3: 5-6 orders'
       ELSE '4: 7+ orders (high tier)'
     END AS loyalty_tier
  FROM customer_orders
)

SELECT
  t.loyalty_tier
  ,COUNT(*) AS orders
  ,ROUND(COUNTIF(EXTRACT(MONTH FROM o.order_date) IN (7, 11, 12)) / COUNT(*), 4) AS share_in_sale_months
FROM `analytics-reboot.ecommerce.sales_customer_analytics` AS o
JOIN customer_tiers AS t
  ON o.customer_id = t.customer_id
WHERE o.order_status = 'Completed'
GROUP BY t.loyalty_tier
ORDER BY t.loyalty_tier;

-- Result:
-- loyalty_tier              orders   share_in_sale_months
-- 1: 1-2 orders              6,665   0.3220
-- 2: 3-4 orders             31,231   0.3160
-- 3: 5-6 orders             41,342   0.3174
-- 4: 7+ orders (high tier)  34,321   0.3176
-- For reference: 3 of 12 months = 25% if orders were spread evenly; all tiers are at ~32%,
-- because order volume is higher in sale months for everyone.
