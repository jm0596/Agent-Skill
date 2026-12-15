# MySQL Query Review Report

**Date:** {{YYYY-MM-DD}}
**Query type:** {{SELECT | INSERT | UPDATE | DELETE | DDL}}
**MySQL version (assumed):** {{e.g. 8.0}}
**Overall score:** {{N}}/10

## Summary

{{2–3 sentences: what the query does and the most important problem.}}

| 🔴 High | 🟠 Medium | 🟢 Low |
|--------|----------|-------|
| {{n}}  | {{n}}    | {{n}} |

## Original query

```sql
{{original query}}
```

## Findings

| # | Severity | Category | Issue | Recommendation |
|---|----------|----------|-------|----------------|
| 1 | {{🔴/🟠/🟢}} | {{Correctness/Performance/Security/Readability}} | {{issue}} | {{fix}} |

### Details

#### 1. {{Finding title}}
{{Why it matters, with the offending snippet and the fix.}}

## Optimized query

```sql
{{rewritten query}}
```

## Suggested indexes

```sql
{{CREATE INDEX statements, or "None needed."}}
```

## Assumptions

- {{Anything assumed about schema, data volume, or version.}}

## Next steps

- [ ] {{e.g. Run EXPLAIN ANALYZE on the optimized query and compare.}}
