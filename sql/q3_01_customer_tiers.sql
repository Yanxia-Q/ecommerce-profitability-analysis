-- Purpose: put every customer into a loyalty tier, based on how often they buy (purchase frequency).
-- Why frequency: loyalty is defined by how often customers come back, not by how much they spend.
--      Spend (CLV) grows with discount-driven buying, which would make Q3 circular.
--      customer_order_count is not used: it does not match the actual number of orders for ~38% of customers,
--      so orders are counted directly from sales_customer_analytics.
-- Method: Step 1: count completed orders per customer and look at the distribution.
--         Step 2: group customers into four tiers and check that every tier is large enough.
-- Definition of tiers (see docs/q3_loyalty_discount_analysis.md, section 3.3):
--         1-2 orders / 3-4 orders / 5-6 orders / 7+ orders.
--         "High-tier" = 7+ completed orders: roughly the top 18% of customers (the 90th percentile is 7 orders).
-- Outcome: 24,748 customers have at least one completed order (1 to 15 orders each, median 4).
--          High tier (7+ orders): 4,343 customers (17.5%). Smallest tier: 3,946 customers, so all tiers are reliable.
-- Note: only completed orders are counted (same rule as Q1 and Q2).


-- Step 1: number of completed orders per customer, and how many customers have each number
WITH customer_orders AS (
  SELECT
    customer_id
    ,COUNT(DISTINCT order_id) AS completed_orders
  FROM `analytics-reboot.ecommerce.sales_customer_analytics`
  WHERE order_status = 'Completed'
  GROUP BY customer_id
)

SELECT
  completed_orders
  ,COUNT(*) AS customers
FROM customer_orders
GROUP BY completed_orders
ORDER BY completed_orders;

-- Result:
-- completed_orders  customers
--  1                1,227
--  2                2,719
--  3                4,181
--  4                4,672
--  5                4,294
--  6                3,312
--  7                2,148
--  8                1,161
--  9                  605
-- 10                  268
-- 11                   93
-- 12                   47
-- 13                   13
-- 14                    4
-- 15                    4
-- Total: 24,748 customers. Median: 4 orders. 90th percentile: 7 orders.


-- Step 2: loyalty tiers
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
    ,completed_orders
    ,CASE
       WHEN completed_orders <= 2 THEN '1: 1-2 orders'
       WHEN completed_orders <= 4 THEN '2: 3-4 orders'
       WHEN completed_orders <= 6 THEN '3: 5-6 orders'
       ELSE '4: 7+ orders (high tier)'
     END AS loyalty_tier
  FROM customer_orders
)

SELECT
  loyalty_tier
  ,COUNT(*) AS customers
  ,ROUND(COUNT(*) / SUM(COUNT(*)) OVER (), 3) AS share_of_customers
  ,MIN(completed_orders) AS min_orders
  ,MAX(completed_orders) AS max_orders
FROM customer_tiers
GROUP BY loyalty_tier
ORDER BY loyalty_tier;

-- Result:
-- loyalty_tier               customers  share_of_customers  min_orders  max_orders
-- 1: 1-2 orders                  3,946               0.159           1           2
-- 2: 3-4 orders                  8,853               0.358           3           4
-- 3: 5-6 orders                  7,606               0.307           5           6
-- 4: 7+ orders (high tier)       4,343               0.175           7          15
