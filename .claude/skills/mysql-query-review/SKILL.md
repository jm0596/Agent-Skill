---
name: mysql-query-review
description: Review a MySQL query for correctness, performance, security and readability, then write a Markdown report. Use when the user shares a MySQL/MariaDB query (SELECT, INSERT, UPDATE, DELETE, DDL) and asks to review, audit, optimize or check it, or asks for a query review report.
---

# MySQL Query Review

Review the given MySQL query and produce a Markdown report using
[report-template.md](report-template.md). A filled-in example is in
[sample-report.md](sample-report.md).

## Inputs

- **Required:** the SQL query (pasted, or a path to a `.sql` file).
- **Optional:** table schemas (`SHOW CREATE TABLE`), `EXPLAIN` output, approximate
  row counts, MySQL version. If they are missing, review anyway and list the
  assumptions you made in the report.

## Review checklist

Go through every category. Only report real findings; skip a check that does not apply.

### 1. Correctness
- `GROUP BY` includes all non-aggregated columns (`ONLY_FULL_GROUP_BY`).
- `NULL` handling: `= NULL` instead of `IS NULL`, `NOT IN` against a subquery that may return NULL.
- `LEFT JOIN` turned into an inner join by a `WHERE` filter on the right table.
- Ambiguous or unqualified column names in joins.
- `UPDATE` / `DELETE` without `WHERE` (or without `LIMIT` on large tables).
- Implicit type conversions (string column compared to a number, mismatched collations).

### 2. Performance
- `SELECT *` instead of the needed columns.
- Functions or arithmetic on indexed columns in `WHERE`/`JOIN` (e.g. `YEAR(created_at) = 2024`, `DATE(col)`) — not sargable.
- Leading wildcard `LIKE '%term'`.
- `OR` across different columns that blocks index use (consider `UNION ALL`).
- Correlated subqueries that can become joins; `IN (SELECT ...)` vs `EXISTS`.
- Missing indexes for `WHERE`, `JOIN`, `ORDER BY` columns — propose a composite index (equality columns first, then range, then sort).
- `ORDER BY RAND()`, large `OFFSET` pagination (suggest keyset pagination).
- `DISTINCT` used to hide duplicate rows from a bad join.
- If `EXPLAIN` is provided: flag `type = ALL`, `Using filesort`, `Using temporary`, high `rows`.

### 3. Security
- Values concatenated into the SQL string (SQL injection risk) — recommend prepared statements / bound parameters.
- Overly broad privileges implied (e.g. DDL in app queries), sensitive columns returned unnecessarily.

### 4. Readability & maintainability
- Consistent keyword casing, indentation, meaningful aliases.
- Explicit `JOIN ... ON` instead of comma joins.
- Magic numbers / hard-coded dates that should be parameters.

## Severity levels

| Severity | Meaning |
|----------|---------|
| 🔴 High   | Wrong results, data loss, security hole, or full scan on a large table |
| 🟠 Medium | Noticeable performance cost or fragile logic |
| 🟢 Low    | Style, readability, minor improvement |

## Output

1. Fill in every section of `report-template.md`.
2. Give an **overall score out of 10** (start at 10; subtract ~3 per High, ~1.5 per Medium, ~0.5 per Low; floor at 1).
3. Always include a **rewritten query** that fixes every finding, plus any suggested `CREATE INDEX` statements.
4. Save the report as `query-review-report.md` in the current working directory
   (or the path the user asks for), then give a 2–3 line summary in chat:
   score, number of findings by severity, and the file path.

Do not run the query against any database unless the user explicitly asks.
