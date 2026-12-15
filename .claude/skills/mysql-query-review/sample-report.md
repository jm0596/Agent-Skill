# MySQL Query Review Report

**Date:** 2026-12-15
**Query type:** SELECT
**MySQL version (assumed):** 8.0
**Overall score:** 3/10

## Summary

The query lists 2024 orders over $100 for customers in a given city, with the customer's name.
Its biggest problems are a `LEFT JOIN` that silently behaves as an inner join, a
city value concatenated into the SQL (injection risk), and a non-sargable date filter
that forces a full scan of `orders`.

| 🔴 High | 🟠 Medium | 🟢 Low |
|--------|----------|-------|
| 2      | 2        | 2     |

## Original query

```sql
select * from orders o left join customers c on o.customer_id = c.id
where YEAR(o.created_at) = 2024 and o.total > 100
and c.city = '" + city + "'
order by o.created_at desc limit 50 offset 10000
```

## Findings

| # | Severity | Category | Issue | Recommendation |
|---|----------|----------|-------|----------------|
| 1 | 🔴 High | Security | City value is concatenated into the SQL string | Use a prepared statement with a bound `?` parameter |
| 2 | 🔴 High | Performance | `YEAR(o.created_at)` prevents index use on `created_at` | Use a date range: `>= '2024-01-01' AND < '2025-01-01'` |
| 3 | 🟠 Medium | Correctness | `LEFT JOIN` + `WHERE c.city = ...` discards unmatched rows, so it is really an `INNER JOIN` | Write `INNER JOIN` to state the intent |
| 4 | 🟠 Medium | Performance | `OFFSET 10000` reads and throws away 10,000 rows | Use keyset pagination on `(created_at, id)` |
| 5 | 🟢 Low | Performance | `SELECT *` returns every column of both tables, including duplicate `id` columns | List only the needed columns |
| 6 | 🟢 Low | Readability | Lower-case keywords, everything on one line | Upper-case keywords, one clause per line |

### Details

#### 1. SQL injection via string concatenation
`c.city = '" + city + "'` builds the SQL from user input. A value such as
`x' OR '1'='1` returns every customer's orders. Bind the value instead:

```sql
WHERE c.city = ?
```

#### 2. Non-sargable date filter
Wrapping `created_at` in `YEAR()` makes MySQL evaluate the function for every row,
so an index on `created_at` cannot be used. A half-open range keeps the filter index-friendly.

#### 3. LEFT JOIN that acts as INNER JOIN
Rows from `orders` with no matching customer get `c.city = NULL`, which the `WHERE`
clause then removes. The result is identical to an `INNER JOIN`; writing it that way
makes the intent clear and gives the optimizer more join-order freedom.

#### 4. Deep OFFSET pagination
MySQL must sort and skip 10,000 rows before returning 50. Pass the last row of the
previous page and seek past it instead.

## Optimized query

```sql
SELECT
    o.id,
    o.created_at,
    o.total,
    c.id   AS customer_id,
    c.name AS customer_name
FROM orders AS o
INNER JOIN customers AS c
        ON c.id = o.customer_id
WHERE c.city = ?
  AND o.created_at >= '2024-01-01'
  AND o.created_at <  '2025-01-01'
  AND o.total > 100
  -- keyset pagination: omit this line for the first page
  AND (o.created_at, o.id) < (?, ?)   -- last created_at, id of previous page
ORDER BY o.created_at DESC, o.id DESC
LIMIT 50;
```

## Suggested indexes

```sql
CREATE INDEX idx_customers_city      ON customers (city, id);
CREATE INDEX idx_orders_cust_created ON orders (customer_id, created_at, total);
```

## Assumptions

- `orders` is large (millions of rows); `customers` is moderate.
- `customers.id` is the primary key; no index exists yet on `customers.city` or `orders.customer_id`.
- The query runs from application code where `city` comes from user input.

## Next steps

- [ ] Run `EXPLAIN ANALYZE` on the optimized query and confirm no `type = ALL` on `orders`.
- [ ] Update the application to use bound parameters for every user-supplied value.
- [ ] Switch the UI from page numbers to "next page" cursors for keyset pagination.
