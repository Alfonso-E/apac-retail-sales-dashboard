# APAC Retail Sales Performance Dashboard

A Power BI dashboard analyzing regional sales performance for a fictional global
e-commerce retailer, built on Google BigQuery with a SQL data model and DAX measures.

> **Note on the data:** this project uses Google's public **synthetic**
> `thelook_ecommerce` dataset. The retailer, customers and orders are generated, not
> real, so the numbers below describe this dataset, not a real business or market.
> The point of the project is the pipeline: SQL views, a star schema, DAX measures, and
> validating the numbers.

> **Headline finding (in this dataset):** APAC is the retailer's largest market — **China alone
> (33.8K customers) exceeds the United States (22.8K)** — and APAC drives **~43% of
> total revenue**, ahead of the Americas and Europe.

![Dashboard overview](assets/screenshots/overview.png)

---

## Problem

A global online retailer wants to understand **where its revenue and growth come from
across regions**, and what's driving the APAC customer base that now leads the company.
This dashboard answers:

- Which **categories and brands** drive revenue, and how is that trending over time?
- Which **regions/countries** (with an APAC focus) are growing or shrinking?
- What is **Average Order Value (AOV)**, and how does it move over time?
- Who are the **top customers**, and what is the **repeat-purchase rate**?

## Key insights

These come from synthetic data, so read them as what the dashboard surfaces, not as
real-world market facts.

1. **APAC is the #1 market** — ~43% of the $8.1M in valid revenue, ahead of the Americas
   (~$3M) and Europe (~$1.5M), led by China as the single largest country.
2. **Sustained growth** — the active customer base expanded from ~820 (2019) to ~22,600
   (2025), with annual revenue climbing from <$0.1M to ~$2.3M over the same span.
3. **~1 in 4 gross order-dollars is lost to cancellations/returns** — valid revenue is
   **$8.1M of $10.8M gross (~25% leakage)** — the clearest operational opportunity.
4. **Healthy retention** — a **30.4% repeat-purchase rate**, with returning customers
   growing from ~1K (2022) to ~5K (2025).
5. **Diversified brand mix** — no single brand dominates; the top 10 (Calvin Klein,
   Diesel, Carhartt…) each contribute a similar ~$0.1–0.15M.

## Data

- **Source:** [`bigquery-public-data.thelook_ecommerce`](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce)
  — a public, synthetic e-commerce dataset hosted in Google BigQuery.
- **Grain:** one row per item sold (`order_items`).
- **Date span:** 2019–2026.
- **Tables used:** `order_items` (fact), `products`, `users`, plus a Date dimension
  built in Power BI.

### Data-quality notes
- Normalized duplicate country labels found during exploration: `Deutschland → Germany`,
  `España → Spain`.
- Revenue is calculated on **valid sales only** (excludes Cancelled / Returned) via an
  `is_valid_sale` flag in the fact view. The first-purchase view is filtered to the same
  population so new/returning-customer counts stay consistent (caught and fixed a
  negative-returning-customers bug during validation).

## Architecture

```
BigQuery (cloud)                 Power BI (Import mode)
─────────────────                ──────────────────────
thelook_ecommerce
  ├─ order_items  ──► vw_fact_sales ─────►  Fact: Sales
  ├─ products     ──► vw_dim_products ───►  Dim: Products  ┐
  └─ users        ──► vw_dim_users ──────►  Dim: Users     ├─ star schema
                  ──► vw_customer_first_order             │
                                            Dim: Date (DAX) ┘
```

**Star schema:** `vw_fact_sales` is the fact table; `Products`, `Users`, and a
DAX-generated `Date` table are the dimensions.

## DAX highlights

Full catalog in [`dax/measures.md`](dax/measures.md). Selected measures:

- **`Revenue YTD`** — `TOTALYTD` over the marked Date table.
- **`Revenue YoY %`** — `SAMEPERIODLASTYEAR` for the prior-year comparison.
- **`% of Category Revenue`** — `ALLEXCEPT` to compute a brand's share within its category.
- **`New Customers`** — uses an **inactive relationship** (`First Purchase Date` → `Date`)
  activated via **`USERELATIONSHIP`** to count first-time buyers per period.
- **`Repeat Purchase Rate`** — `FILTER(VALUES(...), [Total Orders] > 1)` with context
  transition to measure retention.

## Drill-through

Right-click any brand → **Drill through → Brand Detail** for a product-level breakdown.

![Brand detail drill-through](assets/screenshots/drillthrough.png)

## Tech stack

`Google BigQuery` · `SQL (CTEs, window functions)` · `Power BI Desktop` · `DAX` · `Power Query`

## Reproduce it

1. In a BigQuery sandbox, create a `retail` dataset (**US** multi-region) and run the
   scripts in [`scripts/`](scripts/) in order to build the views.
2. Open [`dashboard/retail_sales.pbix`](dashboard/retail_sales.pbix) in Power BI Desktop.
3. Update the BigQuery **billing project ID** in the data source settings to your own,
   then refresh. Apply [`theme.json`](theme.json) via *View → Themes → Browse*.

## Repo structure

```
.
├── scripts/      SQL: exploration + fact/dimension views
├── dax/          DAX measure catalog
├── dashboard/    Power BI .pbix file
├── docs/         build process & decision log
├── assets/       screenshots
└── theme.json    Power BI report theme
```

> 📓 **How it was built:** see [`docs/PROCESS.md`](docs/PROCESS.md) for the full decision
> log — how the business questions were formed, the data-driven reframe to APAC, and the
> bugs caught during validation.

---

_Built by [Alfonso Enriquez](https://github.com/Alfonso-E) — BS Data Science, UA&P._
