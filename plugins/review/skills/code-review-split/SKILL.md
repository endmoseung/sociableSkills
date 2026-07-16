---
name: code-review-split
description: Use when reviewing a pull request too large to inspect reliably in one context, especially when many changed files form several dependency or data-flow groups.
---

# Split a Large Code Review by Dependency

## Overview

Do not split a large pull request by file count or directory alone. Build clusters of
files that must be understood together, review each cluster in a narrow context, then
have a different reviewer challenge every proposed finding.

Default to a review draft. Post comments only when the user explicitly asks.

## When to use

Use this skill when a pull request is roughly 800 changed lines, 10 changed files, or
large enough that one-pass review quality will degrade. Use an ordinary review for a
small, cohesive change.

## Workflow

### 1. Map the change

Read repository instructions, the pull request description, changed files, full diff,
tests, and any included specification. Record the head commit and lines that can accept
an inline comment.

### 2. Build dependency clusters

Group files using the strongest available relationships:

1. imports and calls,
2. shared types, schemas, constants, or generated clients,
3. producer-to-consumer data flow,
4. implementation and its tests,
5. specification acceptance criteria and their implementation.

Keep tests with the code they exercise. Put migrations with the readers and writers
affected by the schema change. If a cluster remains too large, split it at a real
interface boundary. Show the cluster map before reviewing.

### 3. Review clusters independently

Assign one read-only reviewer per cluster. Each reviewer reads complete files, not only
diff fragments, but may comment only on its assigned cluster.

Require structured findings:

```json
{
  "file": "path/to/file",
  "line": 42,
  "severity": "blocking | important | minor",
  "claim": "What is wrong",
  "failure_condition": "When it breaks",
  "impact": "What the user or system observes",
  "evidence": "Code, test, contract, or reproduction supporting the claim"
}
```

Reject style preferences unless repository rules make them requirements.

### 4. Verify findings independently

A reviewer who did not produce the finding must try to disprove it. Check surrounding
code, callers, tests, configuration, and whether another change already handles the
case. Return `CONFIRM`, `REJECT`, or `UNVERIFIED` with a reason.

Only `CONFIRM` findings survive. Keep rejected findings in the report so dropped claims
are auditable.

### 5. Draft or post

Deduplicate confirmed findings across clusters and order them by severity. Prefer the
smallest changed line that demonstrates the problem. If an inline line cannot be
resolved, move the finding to the review summary instead of attaching it to an
unrelated line.

Without explicit permission, output a draft containing:

- cluster map,
- confirmed findings,
- rejected or unverified findings with reasons,
- coverage gaps and commands actually run.

If posting was requested, post only confirmed findings and isolate failures so one
rejected API call does not stop the rest.

## Guardrails

- Never review the local working tree as if it were the pull request head.
- Never let the same reviewer approve its own finding.
- Never invent repository conventions; read them from the repository.
- Never turn uncertainty into a confident comment.
- Never perform destructive cleanup as part of a read-only review.
