# Build Process & Decision Log

This document explains how I built the dashboard and, more importantly, the reasoning
behind the decisions — the data checks I ran, the modeling choices I made, the dead ends I
hit, and the bugs I caught and fixed along the way. The aim is that anyone reading it can
understand *why* the project is shaped the way it is, not just what it contains.

---

## 0. What I set out to do

I wanted to analyze regional sales performance for a global e-commerce retailer from end to
end: starting in a cloud data warehouse, building a SQL data model on top of it, and
surfacing the results in a Power BI dashboard with DAX measures. I deliberately wanted the
whole pipeline to be real — a warehouse-hosted dataset rather than a local CSV — so the
modeling decisions would mirror how a production analytics setup actually works.

The question driving everything was simple: **where does this retailer's revenue and growth
actually come from, and what's behind it?**

---

## 1. Stack & dataset decisions

| Choice | Why I chose it |
|---|---|
| **BigQuery (sandbox)** | A genuine cloud warehouse I could query at scale for free. I wanted to write SQL against a warehouse, not a flat file. |
| **Power BI Desktop** | Its native BigQuery connector means the warehouse → BI link is a real live connection, so the model reflects the source. |
| **`thelook_ecommerce`** | Hosted inside BigQuery already, and it has a realistic transactional shape (orders, products, users) that maps cleanly to a star schema. |
| **Import mode (not DirectQuery)** | The fact table is only ~180K rows. Import is faster and, importantly, lets the time-intelligence DAX evaluate correctly — DirectQuery imposes limits that would have gotten in the way. |

---

## 2. Framing the business problem (and changing course)

My first instinct was a **Philippines / Southeast Asia** lens, since that's the market I
care about most.

**The reality check.** Before committing to that, the first thing I did was profile the
customer base by country:

```
China 33,829 · United States 22,779 · Brasil 14,580 · South Korea 5,323 · ...
```

There were **no Philippine rows at all**, and SEA was effectively absent. Building a
"Philippines" dashboard on top of that would have produced a view that shows nothing the
moment anyone filtered to it — a story the data simply can't support.

**So I changed the framing to APAC**, which the data backs strongly: China is the single
largest customer base in the whole dataset (larger even than the US), so "APAC is the #1
region" is a finding that comes straight out of the numbers rather than one I imposed on
them.

> **What I took from this:** check that the data can support a story *before* building the
> story around it. Letting the data set the framing is what keeps the analysis honest.

### How I formed the business questions

I worked from what genuinely matters when you're trying to understand a retailer's
performance, narrowed to what this dataset can actually answer:

1. **Which categories/brands drive revenue, and how is it trending?**
2. **Which regions are growing or shrinking (with an APAC focus)?**
3. **What is Average Order Value, and how does it move over time?**
4. **Who are the top customers, and what's the repeat-purchase rate?**

Every visual on the final dashboard maps back to one of these four. If a chart didn't
answer one of them, it didn't go on the page.

---

## 3. Day 1 — Exploration & the SQL model

### Exploration before modeling
I ran five profiling queries first — country distribution, date span, row counts,
`status` values, and a raw peek at the fact table — before building anything. They told me
three things that shaped the rest of the project:

- **APAC is the largest region** (my headline).
- **There was dirty data:** `Germany`/`Deutschland` and `Spain`/`España` appeared as
  duplicate spellings of the same country.
- **The data spans 2019–2026**, with 2019 being a very small "ramp-up" year.

### Star schema design
- **Fact** = `order_items` (one row per item sold)
- **Dimensions** = `products`, `users`, and a `Date` table (built later in DAX)

### The four views, and the reasoning inside each

**`vw_fact_sales`** — I kept *every* row but added an `is_valid_sale` flag
(`status NOT IN ('Cancelled','Returned')`).
> I chose a flag over deleting rows so I could still *count* cancellations and returns later
> (they turned out to be a key insight), while revenue measures filter to valid sales only.
> My rule: filter in the measure layer, don't throw data away in the source.

**`vw_dim_users`** — a CTE *cleans* the country labels first
(`Deutschland → Germany`, `España → Spain`), then a second step buckets the cleaned values
into a `region` field (APAC / Americas / Europe).
> Cleaning first means the region logic only ever sees correct names — classify after you've
> normalized, not before.

**`vw_customer_first_order`** — I used a window function
(`MIN(created_at) OVER (PARTITION BY user_id)`) to find each customer's first purchase date.
> A `GROUP BY` would also work, but the window function keeps the door open to row-level
> calculations (running totals, rankings) and is the cleaner expression of "first event per
> customer."

### A gotcha I hit
BigQuery refused to create the views with a *"dataset not found in location US"* error. The
cause: `thelook_ecommerce` lives in the **US** multi-region, and a query runs in a single
location, so my own `retail` dataset had to be created in **US** as well. Co-locating them
resolved it.

### Reconciliation
I checked that valid revenue ($8,109,506.30) came out to ~75% of gross
($10,833,465.79) — the ~25% difference being cancelled and returned orders. That gap later
became one of the most useful findings in the whole analysis.

---

## 4. Version control

I scaffolded the repo with a clear structure (`scripts/`, `dax/`, `dashboard/`, `assets/`)
and a `.gitignore` that blocks credential files (`service-account*.json`). That last part
mattered: the BigQuery connection involves a Google project key, and that must never end up
in version control.

---

## 5. Connecting and modeling in Power BI

- **Billing project ID:** Power BI's BigQuery connector asks for a billing project ID even
  when you're only querying free public data; the sandbox project supplies one.
- **Timestamp vs date mismatch:** `created_at` is a timestamp, but a Date dimension is
  date-granular, so they wouldn't relate. I added an `Order Date` calculated column that
  strips the time. (Doing this upstream in the SQL view would be the cleaner long-term
  approach.)
- **Date table:** built with `CALENDAR` + `ADDCOLUMNS`, then two steps that are easy to
  forget — **Mark as Date Table** (so time intelligence behaves) and **Sort Month by Month
  Number** (so months order Jan→Dec instead of alphabetically).
- **Relationships:** a clean star, fact in the centre, every dimension many-to-one.

---

## 6. The measures (where most of the real work was)

I centralized the measures in a dedicated `_Measures` table. A measure's home table doesn't
affect its result, so keeping them in one place just makes them easy to find — whereas a
calculated *column* is structural and has to live on its source table.

### Verifying the foundation before building on it
I put `Total Revenue`, `Revenue YTD`, `Revenue LY`, and `Revenue YoY %` into a matrix and
checked the behaviour: YTD accumulated then reset each January, last-year matched the prior
year, and the grand total **reconciled to the BigQuery figure ($8,109,506.30) exactly.**
Confirming the model agreed with the source before going further saved me from debugging on
top of a broken foundation.

This also exposed a quirk: 2019 showed a **+1,485% YoY**, simply because 2019 was a tiny
ramp-up year. Not an error — but a reason I later set the trend visuals to focus on the
mature years so that ramp didn't distort the scale.

### The new-vs-returning bug
My first version of the customer measures produced **negative "Returning Customers"** in the
early years, which is impossible.

- **Root cause:** the two measures were defined over *different populations*.
  `Total Customers` counted valid sales only, but `vw_customer_first_order` was built from
  *all* orders, including cancelled ones. A customer whose first-ever order was cancelled got
  flagged as "new" in a year they had no valid sale, pushing New above Total and making
  Returning go negative.
- **Fix:** I filtered the first-order view down to valid sales as well, so both measures
  count the same set of customers. After that, New + Returning = Total in every year, with
  no negatives.

> The lesson I'm keeping: any metrics you combine have to be defined over the same
> population, or they won't add up — literally.

### The DAX I'm most pleased with
- **`USERELATIONSHIP` on an inactive relationship** (`First Purchase Date → Date`) to count
  first-time buyers within a period without breaking the model's main filter path.
- **`ALL` vs `ALLEXCEPT`** to compute share-of-grand-total versus share-within-category.
- **Context transition** (`FILTER(VALUES(...), [Total Orders] > 1)`) for the repeat rate.

### A limitation I chose to document, not hide
At the all-time grain, "% returning" is essentially 0 by definition — over all time, every
customer is "new" exactly once — and a small ~0.5% artifact remained there. I judged it
immaterial because every visual slices by period, where the math is exact, and I wrote it
down rather than papering over it.

---

## 7. The dashboard, and three fixes that mattered

I laid the page out so **every visual answers one of the four business questions**, then
caught three issues while building:

1. **The Year slicer was pinned to 2019.** A numeric range slider had been left on a single
   year, so the whole page showed only 2019 ($81K instead of $8.1M). I switched it to a
   dropdown, which also makes that mistake far less likely.
2. **The `% Returning Customers` card showed 0.51%** — misleading, because that metric is
   grain-sensitive and near-zero at the all-time level. I replaced it with a
   **`Repeat Purchase Rate`** (share of customers with more than one order = 30.4%), which is
   meaningful at any grain.
3. **The trend line looked flat.** Monthly granularity was the wrong altitude for a
   multi-year growth story — each month is a small, noisy number. Switching the axis to
   **Year** made the real growth (≈$0.08M → ≈$2.3M) obvious.

I also added a **drill-through** page so you can go from a brand straight to its product-level
detail.

> What I'm keeping: match the chart's granularity to the question. Year for multi-year
> growth, month for seasonality — the same data tells a different story at each altitude.

---

## 8. Design

A dashboard's job is to communicate a finding clearly, and the first version — while
correct — was visually noisy and hard to read at a glance. So I spent time making the page
*say* what the analysis found:

- A **custom `theme.json`** (a restrained navy palette with one warm accent, gridlines off,
  cleaner type) that restyles every visual consistently.
- **APAC coloured as the accent** while the other regions stay muted, so the region chart
  states the headline instead of leaving the reader to find it.
- **KPI tiles**, a **header band** with a one-line subtitle for context, **horizontal brand
  bars** so the labels read cleanly, and decluttered axes.
- A **slicer fix**: white background rather than white font, since white font would have made
  the dropdown list invisible.

---

## 9. What I took away from it

- Building the full **cloud → SQL → model → DAX → BI** path end to end, rather than skipping
  the warehouse and modeling steps.
- The habit of **letting the data drive the framing** — I changed my regional angle because
  the numbers told me to.
- **Validating my own output:** reconciling the model total back to the source, and tracking
  down the three issues (dirty labels, the revenue leakage, the negative-returning bug)
  instead of trusting the first result that rendered.

The thread through all of it is the same: don't trust the first number that appears —
profile the data, reconcile the totals, and be honest about what the analysis can and can't
say.
