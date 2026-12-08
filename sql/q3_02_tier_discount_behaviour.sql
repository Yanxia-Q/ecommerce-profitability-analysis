-- Purpose: compare how each loyalty tier buys: at full price, with heavy discounts, or in between.
--          If high-tier customers had become dependent on discounts, they would buy full price less often,
--          use heavy discounts more often and pay a higher average discount than the other tiers.
-- Method: join each line in order_items to its customer (via sales_customer_analytics) and to the customer's tier,
--         completed orders only. For each tier:
--         - full_price_share  = share of lines sold at 0% discount
--         - heavy_share_40    = share of lines with a discount of 40% or more ("heavy discount")
--         - heavy_share_30    = same with 30% or more (sensitivity check)
--         - discount_rate     = SUM(discount_amount) / SUM(gross_sales): how much of the list price is given away
--         - cm_pct            = contribution margin / net revenue
--         - shares of customers, revenue and contribution margin; CM per customer
--         Step 2 adds coupon use per order.
-- Definitions (see docs/q3_loyalty_discount_analysis.md, section 3):
--         "Heavy discount" = 40% or more: in Q1, profit per purchase collapses above 40% (about 90% lower than full price).
--         "Full price"     = 0% discount.
-- Outcome: All four tiers behave almost identically:
--          - full price: about 1% of lines in every tier (0.8% to 1.1%)
--          - heavy discounts (40%+): 7.3% to 7.5% of lines in every tier (14.0% to 14.4% at 30%+)
--          - discount rate: 19.3% to 19.8%; CM %: 33.9% to 34.2%; coupon use: about 20% of orders in every tier
--          High-tier customers are not more dependent on discounts than other customers. But they don't buy at
--          full price either: almost nobody does (99% of lines are discounted, across the whole customer base).
--          High tier = 17.5% of customers but 30.3% of contribution margin (CM per customer: USD 3,313 vs USD 692
--          for the 1-2 orders tier).
-- Note: a "line" = one product in an order (one row in order_items).
--       Amounts in USD (7 currency labels in the data, never converted; USD is the most common).


-- Step 1: discount behaviour and profitability by loyalty tier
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
),

tier_lines AS (
  SELECT
    t.loyalty_tier
    ,o.customer_id
    ,i.discount_percentage
    ,i.discount_amount
    ,i.gross_sales
    ,i.gross_sales - i.discount_amount AS net_revenue
    ,i.gross_sales - i.discount_amount - i.product_cost - i.shipping_cost AS cm
  FROM `analytics-reboot.ecommerce.order_items` AS i
  JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
    ON i.order_id = o.order_id
  JOIN customer_tiers AS t
    ON o.customer_id = t.customer_id
  WHERE o.order_status = 'Completed'
)

SELECT
  loyalty_tier
  ,COUNT(DISTINCT customer_id) AS customers
  ,COUNT(*) AS lines
  ,ROUND(COUNTIF(discount_percentage = 0) / COUNT(*), 4) AS full_price_share
  ,ROUND(COUNTIF(discount_percentage >= 0.4) / COUNT(*), 4) AS heavy_share_40
  ,ROUND(COUNTIF(discount_percentage >= 0.3) / COUNT(*), 4) AS heavy_share_30
  ,ROUND(SUM(discount_amount) / SUM(gross_sales), 4) AS discount_rate
  ,ROUND(SUM(cm) / SUM(net_revenue), 4) AS cm_pct
  ,ROUND(SUM(net_revenue) / SUM(SUM(net_revenue)) OVER (), 4) AS share_of_revenue
  ,ROUND(SUM(cm) / SUM(SUM(cm)) OVER (), 4) AS share_of_cm
  ,ROUND(SUM(cm) / COUNT(DISTINCT customer_id), 2) AS cm_per_customer
FROM tier_lines
GROUP BY loyalty_tier
ORDER BY loyalty_tier;

-- Result:
-- loyalty_tier              customers  lines    full_price  heavy_40  heavy_30  discount_rate  cm_pct  share_rev  share_cm  cm_per_customer
-- 1: 1-2 orders                 3,946   19,153   0.0081      0.0751    0.1436    0.1983         0.3385  0.0580     0.0575      691.92
-- 2: 3-4 orders                 8,853   90,002   0.0106      0.0731    0.1399    0.1933         0.3409  0.2761     0.2759    1,478.87
-- 3: 5-6 orders                 7,606  118,842   0.0106      0.0736    0.1396    0.1929         0.3415  0.3632     0.3635    2,268.30
-- 4: 7+ orders (high tier)      4,343   99,031   0.0108      0.0734    0.1399    0.1934         0.3418  0.3026     0.3031    3,312.61
-- Total: 24,748 customers, 327,028 lines (same as the completed lines in Q1), net revenue USD 139.09M (same totals as Q2).


-- Step 2: coupon use per order, by loyalty tier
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
  ,ROUND(COUNTIF(o.coupon_code IS NOT NULL) / COUNT(*), 4) AS coupon_share
FROM `analytics-reboot.ecommerce.sales_customer_analytics` AS o
JOIN customer_tiers AS t
  ON o.customer_id = t.customer_id
WHERE o.order_status = 'Completed'
GROUP BY t.loyalty_tier
ORDER BY t.loyalty_tier;

-- Result:
-- loyalty_tier              orders   coupon_share
-- 1: 1-2 orders              6,665   0.2002
-- 2: 3-4 orders             31,231   0.2008
-- 3: 5-6 orders             41,342   0.2000
-- 4: 7+ orders (high tier)  34,321   0.1985
