-- ============================================================
-- 01_exploration.sql
-- Purpose: understand thelook_ecommerce before modeling.
-- Run each query in the BigQuery console and READ the results.
-- ============================================================

-- 1. Which countries are actually in the data? (drives the region grouping)
--    RESULT: China is #1 (33.8K) > US (22.8K). No Philippines/SEA -> APAC framing.
--    Also surfaced dirty labels: 'Deutschland' (=Germany), 'España' (=Spain).
SELECT country, COUNT(*) AS users
FROM `bigquery-public-data.thelook_ecommerce.users`
GROUP BY country
ORDER BY users DESC;

-- 2. Date span of sales (defines what YoY / YTD is possible)
SELECT MIN(created_at) AS first_sale, MAX(created_at) AS last_sale
FROM `bigquery-public-data.thelook_ecommerce.order_items`;

-- 3. Table sizes (confirms Power BI Import mode is fine)
SELECT
  (SELECT COUNT(*) FROM `bigquery-public-data.thelook_ecommerce.order_items`) AS order_items,
  (SELECT COUNT(*) FROM `bigquery-public-data.thelook_ecommerce.products`)    AS products,
  (SELECT COUNT(*) FROM `bigquery-public-data.thelook_ecommerce.users`)       AS users;

-- 4. order_items.status values (needed for the is_valid_sale flag)
SELECT status, COUNT(*) AS n
FROM `bigquery-public-data.thelook_ecommerce.order_items`
GROUP BY status
ORDER BY n DESC;

-- 5. Eyeball the fact table
SELECT * FROM `bigquery-public-data.thelook_ecommerce.order_items` LIMIT 20;
