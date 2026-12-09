-- Purpose: create the five small summary tables used by the Looker Studio dashboard.
-- Why: BigQuery Sandbox tables expire after 60 days, which would break a dashboard connected to BigQuery.
--      Each query below is run once, and its result is saved as a CSV file (Save results -> CSV) in
--      outputs/dashboard_data/. The CSV files are loaded into Google Sheets, which the dashboard reads
--      (Looker Studio "Google Sheets" connector). Google Sheets do not expire and, unlike the "File Upload"
--      connector, display correctly for public viewers who are not signed in.
-- Method: each export repeats the logic of the analysis files (completed orders only, contribution margin
--         without tax), so the dashboard shows the same numbers as the documents.
--         Shares are kept as fractions (0.249 = 24.9%) and formatted as percentages in Looker Studio.
-- Output files (outputs/dashboard_data/): q1_discount_bands.csv, q2_categories.csv, q2_brands.csv, q3_tiers.csv, q3_months.csv
-- Note: amounts in USD (7 currency labels in the data, never converted; USD is the most common).


-- Export 1 -> q1_discount_bands.csv (same as q1_05_completed_orders.sql, Step 3)
SELECT
  CASE
    WHEN i.discount_percentage = 0 THEN '0%'
    WHEN i.discount_percentage < 0.1 THEN '0%-10%'
    WHEN i.discount_percentage < 0.2 THEN '10%-20%'
    WHEN i.discount_percentage < 0.3 THEN '20%-30%'
    WHEN i.discount_percentage < 0.4 THEN '30%-40%'
    WHEN i.discount_percentage < 0.5 THEN '40%-50%'
    ELSE '50%-60%'
  END AS discount_band
  ,COUNT(*) AS lines
  ,ROUND(AVG(i.quantity), 2) AS avg_units_per_line
  ,ROUND(SUM(i.gross_sales - i.discount_amount - i.product_cost - i.shipping_cost) / SUM(i.quantity), 2) AS cm_per_unit
  ,ROUND(SUM(i.gross_sales - i.discount_amount - i.product_cost - i.shipping_cost) / COUNT(*), 2) AS cm_per_line
FROM `analytics-reboot.ecommerce.order_items` AS i
JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
  ON i.order_id = o.order_id
WHERE o.order_status = 'Completed'
GROUP BY discount_band
ORDER BY discount_band;


-- Export 2 -> q2_categories.csv (same as q2_02_category_profitability.sql, plus shares)
WITH category_totals AS (
  SELECT
    p.product_category
    ,SUM(i.gross_sales - i.discount_amount) AS net_revenue
    ,SUM(i.gross_sales - i.discount_amount - i.product_cost - i.shipping_cost) AS cm
    ,SUM(i.discount_amount) AS discount_amount
    ,SUM(i.gross_sales) AS gross_sales
    ,SUM(i.product_cost) AS product_cost
    ,SUM(i.shipping_cost) AS shipping_cost
  FROM `analytics-reboot.ecommerce.order_items` AS i
  JOIN `analytics-reboot.ecommerce.product_catalog` AS p
    ON i.product_id = p.product_id
  JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
    ON i.order_id = o.order_id
  WHERE o.order_status = 'Completed'
  GROUP BY p.product_category
)

SELECT
  product_category
  ,ROUND(net_revenue, 2) AS net_revenue
  ,ROUND(cm, 2) AS contribution_margin
  ,ROUND(cm / net_revenue, 3) AS cm_pct
  ,ROUND(net_revenue / SUM(net_revenue) OVER (), 3) AS share_of_revenue
  ,ROUND(cm / SUM(cm) OVER (), 3) AS share_of_cm
  ,ROUND(discount_amount / gross_sales, 3) AS discount_rate
  ,ROUND(product_cost / net_revenue, 3) AS product_cost_pct
  ,ROUND(shipping_cost / net_revenue, 3) AS shipping_cost_pct
FROM category_totals
ORDER BY net_revenue DESC;


-- Export 3 -> q2_brands.csv (same as q2_03_brand_profitability.sql; thresholds written in directly)
WITH brand_totals AS (
  SELECT
    p.product_category
    ,p.brand
    ,SUM(i.gross_sales - i.discount_amount) AS net_revenue
    ,SUM(i.gross_sales - i.discount_amount - i.product_cost - i.shipping_cost) AS cm
  FROM `analytics-reboot.ecommerce.order_items` AS i
  JOIN `analytics-reboot.ecommerce.product_catalog` AS p
    ON i.product_id = p.product_id
  JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
    ON i.order_id = o.order_id
  WHERE o.order_status = 'Completed'
  GROUP BY p.product_category, p.brand
),

brand_vs_category AS (
  SELECT
    product_category
    ,brand
    ,net_revenue
    ,cm
    ,cm / net_revenue AS cm_pct
    ,SUM(cm) OVER (PARTITION BY product_category) / SUM(net_revenue) OVER (PARTITION BY product_category) AS category_cm_pct
    ,net_revenue / SUM(net_revenue) OVER (PARTITION BY product_category) AS revenue_share_in_category
  FROM brand_totals
)

SELECT
  product_category
  ,brand
  ,ROUND(net_revenue, 2) AS net_revenue
  ,ROUND(cm_pct, 3) AS cm_pct
  ,ROUND(category_cm_pct, 3) AS category_cm_pct
  ,ROUND(cm_pct - category_cm_pct, 3) AS cm_pct_gap
  ,ROUND(revenue_share_in_category, 3) AS revenue_share_in_category
  ,IF(revenue_share_in_category > 0.10 AND cm_pct - category_cm_pct < -0.03, 'Flagged', 'Not flagged') AS flag
FROM brand_vs_category
ORDER BY product_category, net_revenue DESC;


-- Export 4 -> q3_tiers.csv (same as q3_02_tier_discount_behaviour.sql, Step 1)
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
       WHEN completed_orders <= 2 THEN '1-2 orders'
       WHEN completed_orders <= 4 THEN '3-4 orders'
       WHEN completed_orders <= 6 THEN '5-6 orders'
       ELSE '7+ orders (high tier)'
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
  ,ROUND(COUNT(DISTINCT customer_id) / SUM(COUNT(DISTINCT customer_id)) OVER (), 3) AS share_of_customers
  ,ROUND(SUM(cm) / SUM(SUM(cm)) OVER (), 3) AS share_of_cm
  ,ROUND(SUM(cm) / COUNT(DISTINCT customer_id), 2) AS cm_per_customer
  ,ROUND(COUNTIF(discount_percentage = 0) / COUNT(*), 4) AS full_price_share
  ,ROUND(COUNTIF(discount_percentage >= 0.4) / COUNT(*), 4) AS heavy_discount_share
  ,ROUND(SUM(discount_amount) / SUM(gross_sales), 4) AS discount_rate
FROM tier_lines
GROUP BY loyalty_tier
ORDER BY loyalty_tier;


-- Export 5 -> q3_months.csv (same as q3_03_discount_cycles.sql, Step 1)
SELECT
  EXTRACT(MONTH FROM o.order_date) AS order_month
  ,FORMAT_DATE('%b', o.order_date) AS month_name
  ,COUNT(*) AS lines
  ,ROUND(SUM(i.discount_amount) / SUM(i.gross_sales), 4) AS discount_rate
  ,ROUND(COUNTIF(i.discount_percentage >= 0.4) / COUNT(*), 4) AS heavy_discount_share
FROM `analytics-reboot.ecommerce.order_items` AS i
JOIN `analytics-reboot.ecommerce.sales_customer_analytics` AS o
  ON i.order_id = o.order_id
WHERE o.order_status = 'Completed'
GROUP BY order_month, month_name
ORDER BY order_month;
