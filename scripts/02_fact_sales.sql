-- ============================================================
-- 02_fact_sales.sql
-- The FACT view. Grain = one row per item sold.
--
-- SETUP (one time): in your BigQuery sandbox, create a dataset to hold these
-- views, e.g. named `retail`. Then replace YOUR_PROJECT below with your sandbox
-- project id (top-left of the BigQuery console).
-- ============================================================

CREATE OR REPLACE VIEW `YOUR_PROJECT.retail.vw_fact_sales` AS
SELECT
  id            AS order_item_id,   -- unique key for this grain (one item sold)
  order_id,                         -- groups items into a single order
  user_id,                          -- FK -> vw_dim_users.user_id
  product_id,                       -- FK -> vw_dim_products.product_id
  sale_price,                       -- revenue for this one item
  status,                           -- Complete / Shipped / Processing / Cancelled / Returned
  created_at,                       -- FK -> Date dimension (built in Power BI)

  -- A sale counts toward revenue UNLESS it was Cancelled or Returned:
  --   * Cancelled orders never generated revenue.
  --   * Returned orders were refunded.
  -- We keep ALL rows (so we can still count returns/cancels separately) and let
  -- DAX filter on this flag instead of dropping rows here.
  status NOT IN ('Cancelled', 'Returned') AS is_valid_sale

FROM `bigquery-public-data.thelook_ecommerce.order_items`;
