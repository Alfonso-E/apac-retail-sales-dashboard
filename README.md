# APAC Retail Sales Performance Dashboard

A Power BI dashboard analyzing regional sales performance for a global e-commerce
retailer, built on Google BigQuery with a SQL data model and DAX measures.

> **Headline finding:** APAC is the retailer's largest customer base — **China alone
> (33.8K customers) exceeds the United States (22.8K)**. This dashboard explores where
> growth is coming from across regions, with an APAC lens.

<!-- TODO (Day 6): replace with your hero dashboard screenshot -->
<!-- ![Dashboard overview](assets/screenshots/overview.png) -->

---

## Problem

A global online retailer wants to understand **where its revenue and growth come from
across regions**, and what is driving the APAC customer base that now leads the company.
This dashboard answers:

- Which **categories and brands** drive revenue, and how is that trending year-over-year?
- Which **regions/countries** (with an APAC focus) are growing or shrinking?
- What is **Average Order Value (AOV)**, and how does it move over time?
- Who are the **top customers**, and what is the **repeat-purchase rate**?

## Data

- **Source:** [`bigquery-public-data.thelook_ecommerce`](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce)
  — a public, synthetic e-commerce dataset hosted in Google BigQuery.
- **Grain:** one row per item sold (`order_items`).
- **Date span:** <!-- TODO: fill from exploration query #2 -->
- **Tables used:** `order_items` (fact), `products`, `users`, plus a Date dimension
  built in Power BI.

### Data-quality notes
- Normalized duplicate country labels found during exploration: `Deutschland → Germany`,
  `España → Spain`.
- Revenue is calculated on **valid sales only** (excludes Cancelled / Returned) via an
  `is_valid_sale` flag in the fact view.

## Architecture

```
BigQuery (cloud)                 Power BI (Import mode)
─────────────────                ──────────────────────
thelook_ecommerce
  ├─ order_items  ──► vw_fact_sales ─────►  Fact: Sales
  ├─ products     ──► vw_dim_products ───►  Dim: Products  ┐
  └─ users        ──► vw_dim_users ──────►  Dim: Users     ├─ star schema
                                            Dim: Date (DAX) ┘
```

**Star schema:** `vw_fact_sales` is the fact table; `Products`, `Users`, and a
DAX-generated `Date` table are the dimensions.

## DAX highlights

<!-- TODO (Day 4): list 3-4 of your most interesting measures with a one-line explanation -->
See [`dax/measures.md`](dax/measures.md) for the full measure catalog. Key examples:

- `Revenue YoY %` — `SAMEPERIODLASTYEAR`
- `Revenue YTD` — `TOTALYTD`
- `3-Month Moving Avg Revenue` — `AVERAGEX` over `DATESINPERIOD`
- `% of Category Revenue` — `CALCULATE` with `ALLEXCEPT`

## Key insights

<!-- TODO (Day 6): write 3-5 insights the dashboard reveals -->
1. _Insight 1 …_
2. _Insight 2 …_
3. _Insight 3 …_

## Tech stack

`Google BigQuery` · `SQL (CTEs, window functions)` · `Power BI Desktop` · `DAX` · `Power Query`

## Reproduce it

1. Open the BigQuery console and run the scripts in [`scripts/`](scripts/) in order
   (they create the views in your own sandbox project).
2. Open [`dashboard/retail_sales.pbix`](dashboard/) in Power BI Desktop.
3. Update the BigQuery **billing project ID** in the data source settings to your own,
   then refresh.

## Repo structure

```
.
├── scripts/      SQL: exploration + fact/dimension views
├── dax/          DAX measure catalog
├── dashboard/    Power BI .pbix file
└── assets/       screenshots & demo GIF
```

---

_Built by [Alfonso Enriquez](https://github.com/Alfonso-E) — BS Data Science, UA&P._
