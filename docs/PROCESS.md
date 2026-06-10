# Build Process & Decision Log

A narrative of how this dashboard was built — not just the steps, but the reasoning
behind each decision, the dead ends, and the bugs caught along the way. Written so a
reader can follow *why* the project looks the way it does, not only *what* it contains.

---

## 0. Why this project exists

The goal was a single portfolio project that proves four skills recruiters filter on for
entry-level Data Analyst / Data Scientist roles:

- **DAX** (the hardest to fake)
- **Cloud** (a real warehouse, not a local CSV)
- **SQL** (the universal analyst skill)
- **BI dashboarding** (the visible deliverable)

It was meant to sit alongside an existing crypto-analytics capstone and demonstrate
breadth. Guiding principle throughout: **4–6 polished, well-documented repos beat 15
half-finished ones — quality over quantity.** Every decision below was filtered through
"does this make the project more defensible in an interview?"

---

## 1. Stack & dataset decisions

| Choice | Why |
|---|---|
| **BigQuery sandbox** | Free, no credit card, 1 TB free queries/month. Counts as genuine "cloud warehouse" experience. |
| **Power BI Desktop** | Free on Windows; its **native BigQuery connector** is literally the "cloud" box being demonstrated. |
| **`thelook_ecommerce`** | Already hosted *inside* BigQuery (nothing to upload), and it has a real fact/dimension shape (orders, products, users) — perfect for a star schema. |
| **Import mode (not DirectQuery)** | The fact table is only ~180K rows. Import is faster, works offline, and — critically — lets all the time-intelligence DAX run properly. DirectQuery would have fought us. |

---

## 2. Framing the business problem (and a course-correction)

The original plan was a **Philippines / Southeast Asia** sales lens, for local relevance.

**The reality check.** Before committing to that framing, the very first exploration query
was a country distribution. The result:

```
China 33,829 · United States 22,779 · Brasil 14,580 · South Korea 5,323 · ...
```

**There were zero Philippine rows, and SEA was effectively absent.** This is exactly the
kind of assumption that, left unchecked, would have produced a dashboard where filtering
to "Philippines" shows nothing — and a recruiter would rightly read that as fabricated.

**The decision:** reframe to **APAC**, which the data strongly supports. China is the
single largest customer base *in the entire dataset* (bigger than the US), so "APAC is the
#1 region" is a real, defensible headline rather than a forced one.

> **Lesson:** verify the data can support your story *before* you build the story.
> Honesty isn't just ethics here — it's self-protection in an interview.

### How the four business questions were formed

They sit at the intersection of *what recruiters ask about* and *what this data can
actually answer*:

1. **Which categories/brands drive revenue, and how is it trending?** → tests grouping +
   time intelligence.
2. **Which regions are growing/shrinking (APAC focus)?** → the headline story.
3. **What is AOV and how does it move over time?** → a standard retail KPI.
4. **Who are the top customers and what's the repeat rate?** → retention, the hardest and
   most impressive to model.

Every visual on the final dashboard maps to one of these four. Nothing was added just
because it "looked cool."

---

## 3. Day 1 — Exploration & the SQL model

### Exploration first
Five profiling queries (country distribution, date span, row counts, `status` values, a
raw peek) were run *before any modeling*. They surfaced three things that shaped
everything after:

- **APAC is the largest region** (the headline).
- **Dirty data:** `Germany`/`Deutschland` and `Spain`/`España` were duplicate spellings.
- **Date span: 2019–2026**, with 2019 being a tiny "ramp-up" year.

### Star schema design
- **Fact** = `order_items` (one row per item sold)
- **Dimensions** = `products`, `users`, and a `Date` table (built later in DAX)

### The four views and the reasoning inside them

**`vw_fact_sales`** — kept *every* row but added an `is_valid_sale` flag
(`status NOT IN ('Cancelled','Returned')`).
> **Why a flag instead of deleting rows?** So returns/cancellations can still be *counted*
> later (e.g. a leakage metric), while revenue measures filter to valid only. Rule of
> thumb: **filter in DAX, don't throw data away in SQL.**

**`vw_dim_users`** — a CTE *cleans* the country labels first
(`Deutschland → Germany`, `España → Spain`), then a second step buckets the clean values
into `region` (APAC / Americas / Europe).
> **Why two steps?** So the region logic only ever sees clean names — clean first, classify
> second.

**`vw_customer_first_order`** — used a **window function**
(`MIN(created_at) OVER (PARTITION BY user_id)`) to get each customer's first purchase date.
> **Why a window function over `GROUP BY`?** Both work, but the window-function version was
> the explicit skill to demonstrate, and it's the pattern you'd reuse for running totals
> and rankings.

### A gotcha worth recording
BigQuery refused to create the views with a *"dataset not found in location US"* error.
Cause: `thelook_ecommerce` lives in the **US** multi-region, and a query runs in one
location — so the destination `retail` dataset had to be created in **US** too. Co-locating
them fixed it.

### Reconciliation
Sanity checks confirmed valid revenue ($8,109,506.30) was ~75% of gross ($10,833,465.79) —
the ~25% gap being cancelled/returned orders. This number reappears later as the source of
the strongest business insight.

---

## 4. Version control

The repo was scaffolded with a deliberate structure (`scripts/`, `dax/`, `dashboard/`,
`assets/`) and a `.gitignore` that **blocks credential keys** (`service-account*.json`) —
important because a BigQuery connection involves a Google project key that must never be
committed.

Two deliberate calls:
- Commits authored as the developer (not a leftover Git identity), since it's a
  recruiter-facing repo.
- The repo was given **topics** (`power-bi`, `bigquery`, `dax`, `sql`…) so it surfaces when
  recruiters browse GitHub by skill.

---

## 5. Day 2–3 — Connecting and modeling in Power BI

- **The billing-project-ID gotcha:** Power BI's BigQuery connector needs a *billing project
  ID* even when querying only free public data. The sandbox project supplies one.
- **Timestamp vs date mismatch:** `created_at` is a timestamp, but a Date dimension is
  date-granular — they won't join. Fixed with an `Order Date` calculated column that strips
  the time. (Noted: doing this upstream in SQL is the cleaner production approach.)
- **Date table** built with `CALENDAR` + `ADDCOLUMNS`, then two easily-missed steps:
  **Mark as Date Table** (so time-intelligence behaves) and **Sort Month by Month Number**
  (so months sort Jan→Dec, not alphabetically).
- **Relationships:** a clean star — fact in the center, all dimensions many-to-one.

---

## 6. Day 4 — Measures (where the real rigor lived)

Measures were centralized in a dedicated `_Measures` table.
> **Why?** A measure's home table is purely cosmetic — it doesn't affect the result — so
> centralizing keeps them findable. A calculated *column*, by contrast, is structural and
> must live on its source table.

### Verifying the foundation before piling on
A matrix of `Total Revenue`, `Revenue YTD`, `Revenue LY`, `Revenue YoY %` was checked:
YTD accumulated then reset each January, LY matched the prior year, and the grand total
**reconciled to the BigQuery figure ($8,109,506.30) to the cent.** The Power BI model
agreed with the source — the check most people skip.

This also surfaced a data characteristic: 2019 YoY showed **+1,485%**, because 2019 was a
near-empty ramp-up year. Not a bug — but a reason to later filter trend visuals to recent
years so the ramp didn't distort the scale.

### The new-vs-returning bug (the best story in the project)
The first version of New / Returning customers produced **negative Returning Customers** in
early years — impossible.

- **Root cause:** a *population mismatch*. `Total Customers` counted **valid** sales only,
  but `vw_customer_first_order` was built from **all** orders (including cancelled). A
  customer whose first-ever order was cancelled got counted as "new" in a year they had no
  valid sale → New > Total → negative Returning.
- **Fix:** filter the first-order view to valid sales too, so both measures count the *same
  population*. After the fix, New + Returning = Total in every year, with no negatives.

> **Lesson:** metrics that are combined must be defined over the *same* population.

### Advanced DAX demonstrated
- **`USERELATIONSHIP` on an inactive relationship** (`First Purchase Date → Date`) to count
  first-time buyers per period.
- **`ALL` vs `ALLEXCEPT`** for grand-total share vs within-category share.
- **Context transition** (`FILTER(VALUES(...), [Total Orders] > 1)`) for the repeat rate.

### A known, accepted limitation
At the *all-time* grain, "% returning" is ~0 by definition (everyone is "new" exactly once
over all time), and a 0.5% artifact remained. This was judged **immaterial** because every
visual slices by period, where the math is exact — documented rather than hidden.

---

## 7. Day 5 — Dashboard, and three fixes that mattered

The layout was drawn so **every visual answers one of the four business questions**.

Three issues caught and fixed:

1. **Year slicer stuck on 2019.** A numeric range slider had been pinned to a single year,
   making the whole page show only 2019 ($81K instead of $8.1M). Fixed by switching to a
   dropdown — and noting that range sliders invite exactly this mistake.
2. **`% Returning Customers` card read 0.51%** — misleading, because it's grain-sensitive
   and meaningless at the all-time level. **Replaced with `Repeat Purchase Rate`**
   (share of customers with >1 order = 30.4%), which is meaningful at any grain.
3. **The trend line looked flat.** Monthly granularity was the wrong *altitude* for a
   multi-year growth story — each month is small and noisy. Switching the axis to **Year**
   made the growth (≈$0.08M → ≈$2.3M) obvious.

A **drill-through** page (brand → product detail) was added — a genuinely senior touch.

> **Lesson:** match the chart's granularity to the story's altitude. Year for multi-year
> growth, month for seasonality.

---

## 8. Design polish — honest assessment

The analytics were already above the typical fresh-grad bar; the *design* read as
"default Power BI." Because a recruiter's first impression is a 5-second visual scan,
polish has high ROI even though it's cheap to do.

Applied:
- A **custom `theme.json`** (navy palette, one warm accent, gridlines off, cleaner fonts)
  imported in one click to restyle every visual at once.
- **APAC made the hero** — coloured the accent orange while neighbours went muted, so the
  chart *states* the thesis.
- **KPI tiles**, a **navy header band** with title + subtitle, **horizontal brand bars**
  (readable labels), and decluttered axes.
- **Slicer fix:** white *background* (not white font — which would have made the dropdown
  list invisible).

---

## 9. What this project demonstrates

- A complete **cloud → SQL → model → DAX → BI** pipeline, not a single-file chart deck.
- **Analyst judgment:** reframing when the data didn't match the plan, reconciling totals
  to source, and catching three real issues (dirty labels, revenue leakage, the
  negative-returning bug) by validating its own numbers.
- **Communication:** a dashboard where every visual earns its place, plus this write-up.

The thread running through all of it: **don't trust the first number that renders —
verify, reconcile, and be honest about limitations.**
