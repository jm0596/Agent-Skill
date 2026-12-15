# PySpark code review

**Source:** `PySpark Review Example` (cells 2–3)  
**Reviewed:** 2026-12-15  
**Runtime verification:** Not executed; findings are static code review. Spark version and compute type were not determined.

## Summary

The notebook has a clear, self-contained dataflow: it creates sample order and customer data, filters paid orders, left-joins customer regions with null fallback, and aggregates revenue by region. Two improvements address monetary precision and year-boundary semantics; no correctness failure is visible in the supplied sample data.

## Findings

| Severity | Location | Finding | Recommendation |
| --- | --- | --- | --- |
| Medium | Cell 2, `orders` schema | `amount double` is binary floating point, which can introduce rounding error when summing monetary revenue. | Change the field declaration to `amount decimal(18,2)`; the existing literals remain valid and Spark sums the decimal type exactly. |
| Medium | Cell 3, `where` clause | `paid_orders_2026` enforces only `order_date >= 2026-01-01`, so orders from 2027 onward would also qualify under the variable's intended 2026 scope. The supplied rows do not expose this, but the predicate is not robust to later data. | Add `& (F.to_date(F.col("o.order_date")) < F.lit("2027-01-01").cast("date"))` to enforce the full calendar year. |

## Strengths

* The left join and `coalesce(trim(region), "unknown")` retain unmatched orders and provide an explicit fallback rather than silently dropping rows.
* `countDistinct(order_id)` prevents inflated order counts if a customer ever has duplicate region rows.
* The transformation uses native Spark expressions and ends with one distributed aggregation and a single display action.

## Suggested next steps

1. Change `amount` to `decimal(18,2)` and add the 2027 upper date bound.
2. If execution is permitted afterward, validate that the refunded and 2025 rows are excluded, region totals reconcile to paid revenue, and blank regions become `unknown`.

## Limitations

Static review only; no runtime execution or data validation was performed.