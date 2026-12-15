# MySQL Query Review Skill for Claude Code

A [Claude Code](https://claude.com/claude-code) skill that reviews a MySQL query and writes the results to a Markdown report.

It checks four areas:

- **Correctness:** `NULL` comparisons, `GROUP BY` rules, joins that silently drop rows, `UPDATE`/`DELETE` without `WHERE`.
- **Performance:** `SELECT *`, functions on indexed columns, leading-wildcard `LIKE`, correlated subqueries, deep `OFFSET` paging, missing indexes.
- **Security:** values concatenated into SQL (SQL injection).
- **Readability:** join style, formatting, hard-coded values.

Each finding is rated 🔴 High, 🟠 Medium or 🟢 Low. The report gives the query a score out of 10 and always includes a rewritten query and suggested `CREATE INDEX` statements.

The skill only reads the query. It never runs it against a database unless you ask.

## Repository layout

```
.
├── .claude/skills/mysql-query-review/
│   ├── SKILL.md              # Instructions Claude follows: checklist, severity, scoring
│   ├── report-template.md    # Layout of the generated report
│   └── sample-report.md      # Worked example of a finished report
├── test-query.sql            # Query with deliberate problems, for trying the skill
├── query-review-report.md    # Report generated from test-query.sql
└── README.md
```

## Usage

1. Open this folder in Claude Code. The skill lives in `.claude/skills/`, so Claude Code loads it for this project automatically. Restart Claude Code if you added the skill during a session.
2. Ask for a review in either of these ways:

   ```
   /mysql-query-review test-query.sql
   ```

   or in plain words:

   ```
   Review the MySQL query in test-query.sql
   ```

   You can also paste a query straight into the chat.
3. The report is saved as `query-review-report.md` in the working folder. Ask for a different path if you want it somewhere else.

### Getting a more accurate review

The skill works from the query alone, but it gives better advice if you also provide:

- table definitions (`SHOW CREATE TABLE <table>;`)
- `EXPLAIN` or `EXPLAIN ANALYZE` output
- approximate row counts
- your MySQL version

Without these, the report lists the assumptions it made.

## Report contents

| Section | What it contains |
|---------|------------------|
| Header | Date, query type, MySQL version, overall score |
| Summary | What the query does, its main problem, and a count of findings by severity |
| Findings | A table of every problem with its severity, category and fix, plus details for the important ones |
| Optimized query | A rewrite that fixes every finding |
| Suggested indexes | `CREATE INDEX` statements |
| Assumptions | Anything guessed about the schema, data size or intent |
| Next steps | A checklist for following up |

See [sample-report.md](.claude/skills/mysql-query-review/sample-report.md) for an example.

## Scoring

The score starts at 10. Each High finding takes off about 3 points, each Medium about 1.5, and each Low about 0.5. The lowest possible score is 1.

## Customizing

- **Add or change checks:** edit the checklist in [SKILL.md](.claude/skills/mysql-query-review/SKILL.md).
- **Change the report layout:** edit [report-template.md](.claude/skills/mysql-query-review/report-template.md).
- **Use it in every project:** copy the `mysql-query-review` folder to `~/.claude/skills/`.
