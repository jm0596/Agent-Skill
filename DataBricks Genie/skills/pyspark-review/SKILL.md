---
name: pyspark-review
description: Review PySpark code without running it and write a concise Markdown report with evidence-based findings and recommendations. Use when the user asks to review PySpark code and generate a code review report.
---

# PySpark code review and Markdown report

Review the requested file, notebook cell(s), or code snippet and save a simple report as a `.md` file. Keep the review scoped to the supplied code; do not execute the reviewed code or change the code unless the user explicitly asks for repairs.

## Workflow

1. Read the complete PySpark code, including relevant imports, surrounding cells, and configuration. Note the Spark version or compute type when known; otherwise state that it was not determined.
2. Analyze behavior first: preserve the author's intended semantics and verify transformations, filters, joins, aggregations, writes, and error handling instead of only checking style.
3. Prioritize findings by impact: correctness/data loss, security, reliability, performance, compatibility, and readability.
4. Save the report in Markdown, preferably beside the reviewed file as `<source-name>-review.md`, or at another path requested by the user. If the source is a notebook, derive the name from the notebook title.
5. Confirm the report exists and contains findings backed by code locations; state clearly that runtime behavior was not verified when the code was not executed.

## Review checklist

Use only checks relevant to the code:

- **Correctness:** schema and type assumptions; null/empty/NaN handling; date and timestamp semantics; filter and join conditions; grouping, ordering, deduplication, and partition expectations.
- **Data movement:** unnecessary `collect`, `toPandas`, driver-side loops, Python/pandas UDFs, or local Python rewrites that undermine Spark's distributed execution. Prefer native Spark expressions when an equivalent exists.
- **Spark operations:** expensive shuffles or repeated actions; scans inside loops; unbounded growth from joins or aggregations; missing limits where an unordered top-N is presented; concerns about `cache`/`persist` without a reuse benefit.
- **I/O and writes:** supported formats, output modes and overwrites, partitioning, checkpointing for streaming sinks, schema enforcement, and file/table targets.
- **Structured Streaming:** output mode, checkpoint location, trigger, watermark/event-time handling, sink configuration, and query lifecycle.
- **Compatibility:** Spark Connect/classic compatibility, pandas API availability, Spark version-specific functions, and deprecated APIs. Do not invent replacements.
- **Security:** SQL injection or unsafe command execution from user-controlled values; unsafe paths and credentials; overly broad writes. Recommend parameterized SQL, validated inputs, or secrets management when applicable.
- **Maintainability:** duplication, unclear naming, dead code, and tests or validation that would materially reduce risk.

Keep recommendations practical and scoped. Avoid suggesting a rewrite if a small, behavior-preserving change addresses the issue. Mark uncertain findings as questions rather than asserting facts.

## Report template

```markdown
# PySpark code review

**Source:** `<file or notebook and cell range>`  
**Reviewed:** `<UTC date>`  
**Runtime verification:** Not executed; findings are static code review.

## Summary

One short paragraph: overall assessment, the highest-impact issue, and whether the code is safe to use as reviewed.

## Findings

| Severity | Location | Finding | Recommendation |
| --- | --- | --- | --- |
| High | `path:12-18` | ... | ... |
| Medium | `path:30` | ... | ... |

Use **High**, **Medium**, **Low**, or **Info**. Omit the table only if there are no findings. Every finding needs a concrete code location and a specific recommendation.

## Strengths

* Two or three genuine strengths supported by the code.

## Suggested next steps

1. Apply the highest-priority fixes first.
2. Add or run the targeted validation named above when the user permits execution.

## Limitations

Static review only; no runtime execution or data validation was performed.
```
