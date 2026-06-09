# DAX Measure Catalog

> Fill this in on Day 4 as you build each measure. For each one, paste the DAX and add
> a one-line explanation of what it does and why it matters.

## Base measures
- [ ] `Total Revenue` — sum of valid sale_price
- [ ] `Total Orders` — distinct order count
- [ ] `Average Order Value` — `DIVIDE(Total Revenue, Total Orders)`

## Time intelligence
- [ ] `Revenue YoY %` — `SAMEPERIODLASTYEAR`
- [ ] `Revenue YTD` — `TOTALYTD`
- [ ] `3-Month Moving Avg Revenue` — `AVERAGEX` over `DATESINPERIOD`

## Ranking & share
- [ ] `Top N Products` / `Top N Brands` — `RANKX` or `TOPN`
- [ ] `% of Category Revenue` — `CALCULATE` + `ALLEXCEPT`

## Customer
- [ ] `New vs Returning Customers` — `CALCULATE` + filter on first_purchase_at
- [ ] `Repeat Purchase Rate`

---

### Template

```dax
Measure Name =
VAR ...
RETURN ...
```
_What it answers:_ …
