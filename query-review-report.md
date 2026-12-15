# MySQL Query Review Report

**Date:** 2026-12-15
**Query type:** SELECT
**MySQL version (assumed):** 8.0
**Overall score:** 1/10

## Summary

The query is meant to list this month's top-selling Electronics "phone" products with their supplier name and order count.
As written, it can never return a row: `p.discontinued != NULL` is never true. If that were fixed, MySQL 8 would still reject the query because of `GROUP BY` with `SELECT *`. The "this month" filter is also on the date the product was added, not the order date, so the counts would answer a different question. The rewrite below fixes all of these and replaces the per-row subquery with a single join.

| 🔴 High | 🟠 Medium | 🟢 Low |
|--------|----------|-------|
| 3      | 3        | 3     |

## Original query

```sql
select *, (select count(*) from order_items oi where oi.product_id = p.id) as order_count
from products p, suppliers s
where p.supplier_id = s.id
and p.category = 'Electronics'
and DATE_FORMAT(p.created_at, '%Y-%m') = '2026-12'
and p.name like '%phone%'
and p.discontinued != NULL
group by p.supplier_id
order by order_count desc;
```

## Findings

| # | Severity | Category | Issue | Recommendation |
|---|----------|----------|-------|----------------|
| 1 | 🔴 High | Correctness | `p.discontinued != NULL` is always unknown, never true, so the query always returns 0 rows | Use `IS NULL` (active products) or `IS NOT NULL` |
| 2 | 🔴 High | Correctness | `SELECT *` with `GROUP BY p.supplier_id` fails under `ONLY_FULL_GROUP_BY` (MySQL 8 default). Without that mode, it returns one random product per supplier | Group at the product level and list every non-aggregated column |
| 3 | 🔴 High | Correctness | "This month" filters `p.created_at` (when the product was added), while `order_count` counts orders from all time | Filter on the order date and count only orders in that period |
| 4 | 🟠 Medium | Performance | Correlated subquery runs `COUNT(*)` on `order_items` once per product | Replace with a `JOIN` + `COUNT(DISTINCT oi.order_id)` |
| 5 | 🟠 Medium | Performance | `DATE_FORMAT(p.created_at, ...)` wraps the column, so its index can't be used | Use a half-open range: `>= '2026-12-01' AND < '2027-01-01'` |
| 6 | 🟠 Medium | Performance | `LIKE '%phone%'` has a leading wildcard, so every matching-category row is scanned | Accept it if the category filter is selective; otherwise add a `FULLTEXT` index |
| 7 | 🟢 Low | Performance | `SELECT *` returns every column from both tables, including two `id` columns | Select only the columns the report needs |
| 8 | 🟢 Low | Readability | Comma join, lower-case keywords, and hard-coded values (`'Electronics'`, `'2026-12'`, `'%phone%'`) | Use `INNER JOIN ... ON`, upper-case keywords, and bound parameters |
| 9 | 🟢 Low | Correctness | "Top-selling" but no `LIMIT`, so every product is returned | Add `LIMIT 10` (or a parameter) |

### Details

#### 1. Comparing with NULL using `!=`
In SQL, any comparison with `NULL` (`=`, `!=`, `<>`) gives `NULL` (unknown). The `WHERE` clause keeps only rows where the condition is true, so this filter removes every row:

```sql
and p.discontinued != NULL   -- always UNKNOWN → 0 rows
```

Use `p.discontinued IS NULL` to keep active products. If the column is a 0/1 flag rather than a nullable date, use `p.discontinued = 0` instead.

#### 2. GROUP BY grain does not match SELECT
`GROUP BY p.supplier_id` makes one row per supplier, but `SELECT *` asks for product columns. MySQL 8 raises:

```
ERROR 1055: Expression #1 of SELECT list is not in GROUP BY clause and contains nonaggregated column ...
```

On servers with `ONLY_FULL_GROUP_BY` turned off, each supplier would show one arbitrary product. The question is about products, so group by product.

#### 3. Date filter on the wrong table
`DATE_FORMAT(p.created_at, '%Y-%m') = '2026-12'` keeps products *added* in December, and the subquery counts *all* their orders ever. A product launched last year that sold well this month would be left out. Join to `orders` and filter `o.created_at`.

#### 4. Correlated subquery
`(select count(*) from order_items oi where oi.product_id = p.id)` runs once for each product row. A join with a single `GROUP BY` counts everything in one pass and makes the date filter from finding 3 easy to add. `COUNT(DISTINCT oi.order_id)` counts orders rather than order lines.

#### 5. Non-sargable date expression
Wrapping a column in a function makes MySQL compute it for every row, so an index on that column can't be used. A half-open range on the raw column can use the index and handles times late on the last day correctly.

## Optimized query

```sql
SELECT
    p.id                        AS product_id,
    p.name                      AS product_name,
    s.name                      AS supplier_name,
    COUNT(DISTINCT oi.order_id) AS order_count
FROM products AS p
INNER JOIN suppliers   AS s  ON s.id  = p.supplier_id
INNER JOIN order_items AS oi ON oi.product_id = p.id
INNER JOIN orders      AS o  ON o.id  = oi.order_id
WHERE p.category     = ?          -- 'Electronics'
  AND p.discontinued IS NULL      -- active products only
  AND p.name LIKE ?               -- '%phone%'
  AND o.created_at  >= ?          -- '2026-12-01'
  AND o.created_at  <  ?          -- '2027-01-01'
GROUP BY p.id, p.name, s.name
ORDER BY order_count DESC
LIMIT 10;
```

## Suggested indexes

```sql
-- Find Electronics, non-discontinued products quickly
CREATE INDEX idx_products_category_disc ON products (category, discontinued);

-- Find this month's orders by date range (InnoDB appends the PK id)
CREATE INDEX idx_orders_created_at ON orders (created_at);

-- Join orders → order_items → products without table lookups
CREATE INDEX idx_order_items_order_product ON order_items (order_id, product_id);

-- Optional: only if '%phone%' searches over a large catalogue are slow
-- (would then use MATCH(p.name) AGAINST(? IN BOOLEAN MODE) instead of LIKE)
-- CREATE FULLTEXT INDEX ft_products_name ON products (name);
```

## Assumptions

- No schema was provided. Assumed tables: `products(id PK, name, category, supplier_id, discontinued, created_at)`, `suppliers(id PK, name)`, `order_items(id, order_id, product_id, ...)`, `orders(id PK, created_at)`.
- `discontinued` is a nullable date (NULL = still sold), and the goal is to list active products. If the opposite is intended, use `IS NOT NULL`. If it is a 0/1 flag, use `= 0`.
- "Top-selling" means most distinct orders in December 2026. If it should be units sold, use `SUM(oi.quantity)` instead.
- "Top" means top 10.
- `orders` and `order_items` are large; `products` and `suppliers` are moderate.

## Next steps

- [ ] Confirm the meaning of `discontinued` and the "top-selling" measure (orders vs. units).
- [ ] Run `EXPLAIN ANALYZE` on the optimized query and check for no `type = ALL` on `orders` / `order_items`.
- [ ] Create the suggested indexes in a staging environment and compare timings.
- [ ] Pass category, name pattern and date range as bound parameters from the application.
