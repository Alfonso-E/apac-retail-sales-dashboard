# DAX Measure Catalog

All measures live in the `_Measures` table. Calculated **columns** live on their source
table (noted below). Revenue/customer logic counts **valid sales only**
(`is_valid_sale = TRUE`, i.e. excludes Cancelled/Returned).

---

## Calculated columns (not measures)

```dax
-- on vw_fact_sales: strips the time component so it can join to the Date dimension
Order Date =
DATE ( YEAR ( vw_fact_sales[created_at] ), MONTH ( vw_fact_sales[created_at] ), DAY ( vw_fact_sales[created_at] ) )
```
```dax
-- on vw_customer_first_order: date-only first-purchase, used by an INACTIVE
-- relationship to Date[Date] (activated via USERELATIONSHIP in New Customers)
First Purchase Date =
DATE ( YEAR ( vw_customer_first_order[first_purchase_at] ), MONTH ( vw_customer_first_order[first_purchase_at] ), DAY ( vw_customer_first_order[first_purchase_at] ) )
```

---

## Base measures

```dax
Total Revenue =
CALCULATE ( SUM ( vw_fact_sales[sale_price] ), vw_fact_sales[is_valid_sale] = TRUE )
```
_The base measure. Revenue from valid sales only._

```dax
Total Orders =
CALCULATE ( DISTINCTCOUNT ( vw_fact_sales[order_id] ), vw_fact_sales[is_valid_sale] = TRUE )
```
_Distinct valid orders — kept consistent with revenue._

```dax
Average Order Value = DIVIDE ( [Total Revenue], [Total Orders] )
```
_DIVIDE returns blank (not an error) on zero orders._

---

## Time intelligence

```dax
Revenue YTD = TOTALYTD ( [Total Revenue], 'Date'[Date] )
```
```dax
Revenue LY = CALCULATE ( [Total Revenue], SAMEPERIODLASTYEAR ( 'Date'[Date] ) )
```
```dax
Revenue YoY % = DIVIDE ( [Total Revenue] - [Revenue LY], [Revenue LY] )   -- format as %
```
```dax
Revenue 3M Moving Avg =
VAR Period = DATESINPERIOD ( 'Date'[Date], MAX ( 'Date'[Date] ), -3, MONTH )
RETURN DIVIDE ( CALCULATE ( [Total Revenue], Period ), 3 )                  -- use on a monthly axis
```

---

## Share & ranking

```dax
% of All Revenue =
DIVIDE ( [Total Revenue], CALCULATE ( [Total Revenue], ALL ( vw_dim_products ) ) )
```
_Share of grand total — `ALL` clears every product filter._

```dax
% of Category Revenue =
DIVIDE (
    [Total Revenue],
    CALCULATE ( [Total Revenue], ALLEXCEPT ( vw_dim_products, vw_dim_products[category] ) )
)
```
_Share within a category — `ALLEXCEPT` keeps category, drops other product filters._

```dax
Brand Revenue Rank =
IF (
    HASONEVALUE ( vw_dim_products[brand] ),
    RANKX ( ALL ( vw_dim_products[brand] ), [Total Revenue], , DESC )
)
```
_`HASONEVALUE` stops the Total row from being ranked._

---

## Customer (new vs returning)

> Requires an **inactive** relationship `vw_customer_first_order[First Purchase Date]` →
> `Date[Date]`, activated per-measure with `USERELATIONSHIP`.

```dax
New Customers =
CALCULATE (
    DISTINCTCOUNT ( vw_customer_first_order[user_id] ),
    USERELATIONSHIP ( vw_customer_first_order[First Purchase Date], 'Date'[Date] )
)
```
_Customers whose first valid purchase falls in the selected period._

```dax
Total Customers =
CALCULATE ( DISTINCTCOUNT ( vw_fact_sales[user_id] ), vw_fact_sales[is_valid_sale] = TRUE )
```
```dax
Returning Customers = [Total Customers] - [New Customers]
```
```dax
% Returning Customers = DIVIDE ( [Returning Customers], [Total Customers] )   -- format as %
```

**Validation:** New + Returning = Total at every year/month grain; no negative values.
First-order view is filtered to valid sales so it counts the same population as revenue.
