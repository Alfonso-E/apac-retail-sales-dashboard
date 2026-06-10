-- ============================================================
-- 03_dimensions.sql
-- The DIMENSION views. Replace YOUR_PROJECT with your sandbox project id,
-- and make sure the `retail` dataset exists first (see 02_fact_sales.sql).
-- ============================================================


-- ------------------------------------------------------------
-- vw_dim_products — describes each product sold.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW `YOUR_PROJECT.retail.vw_dim_products` AS
SELECT
  id    AS product_id,     -- PK, joins to vw_fact_sales.product_id
  name  AS product_name,
  brand,
  category,
  department,              -- e.g. Men / Women
  cost,                    -- what the retailer paid (enables margin analysis later)
  retail_price             -- list price
FROM `bigquery-public-data.thelook_ecommerce.products`;


-- ------------------------------------------------------------
-- vw_dim_users — describes each customer.
-- Two jobs: (1) CLEAN the dirty country labels found during exploration,
--           (2) BUCKET each country into a region for the geo breakdown.
-- A CTE does the cleaning first so the region CASE can trust country_clean.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW `YOUR_PROJECT.retail.vw_dim_users` AS
WITH cleaned AS (
  SELECT
    id AS user_id,         -- PK, joins to vw_fact_sales.user_id
    age,
    gender,
    city,
    traffic_source,        -- how the customer arrived (Search, Email, etc.)
    -- Fix duplicate spellings caught in exploration query #1:
    CASE
      WHEN country = 'Deutschland' THEN 'Germany'
      WHEN country = 'España'      THEN 'Spain'
      ELSE country
    END AS country_clean
  FROM `bigquery-public-data.thelook_ecommerce.users`
)
SELECT
  user_id,
  age,
  gender,
  city,
  traffic_source,
  country_clean AS country,
  -- Region grouping based on the countries actually present in the data.
  -- Everything not APAC/Americas is European here, so ELSE = 'Europe'.
  CASE
    WHEN country_clean IN ('China', 'South Korea', 'Japan', 'Australia') THEN 'APAC'
    WHEN country_clean IN ('United States', 'Brasil', 'Colombia')        THEN 'Americas'
    ELSE 'Europe'
  END AS region
FROM cleaned;


-- ------------------------------------------------------------
-- vw_customer_first_order — first purchase date per customer.
-- Lets us flag NEW vs RETURNING customers in DAX later.
--
-- WINDOW FUNCTION: MIN(created_at) OVER (PARTITION BY user_id) computes each
-- customer's earliest order WITHOUT collapsing rows (unlike GROUP BY). We then
-- use SELECT DISTINCT to keep one row per customer.
--
-- IMPORTANT: filter to VALID sales (exclude Cancelled/Returned) so this view counts
-- the SAME population as the revenue/customer measures. Without this, a customer whose
-- first order was cancelled is flagged "new" in a year they have no valid sale, which
-- makes Returning Customers (= Total - New) go negative.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW `YOUR_PROJECT.retail.vw_customer_first_order` AS
WITH valid_purchases AS (
  SELECT user_id, created_at
  FROM `bigquery-public-data.thelook_ecommerce.order_items`
  WHERE status NOT IN ('Cancelled', 'Returned')   -- align with is_valid_sale
)
SELECT DISTINCT
  user_id,
  MIN(created_at) OVER (PARTITION BY user_id) AS first_purchase_at  -- first VALID purchase
FROM valid_purchases;
