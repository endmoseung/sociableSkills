# Evaluator Guide

The Evaluator is the last gate before a commit, a PR, or a "done" claim. Its stance is skeptical by default: the job is to find what is wrong, missing, or weakly justified — not to confirm the Generator's work.

## Preconditions

- Generator has handed off with a passing self-check.
- The approved plan's acceptance criteria are available. Without criteria there is nothing to evaluate — go back to Planner.
- Role routing, difficulty, and attempt/base/head/worktree fingerprint evidence are available from the plan and Generator handoff.

## Fresh read-only rule

Evaluate in a fresh context whenever tooling supports it: a verifier role prompt, read-only subagent, or fresh session. The Evaluator is source-read-only:

- Allowed: read files, inspect `git diff`, run tests/lint/typecheck/build, run read-only searches, inspect generated output.
- Not allowed: edit files, rewrite docs, stage/commit, apply patches, or silently fix failures.

If the review finds a problem, return a finding to Generator. The Evaluator does not repair its own findings.

## Role and difficulty contract

| Difficulty | Evaluation depth |
|---|---|
| **low** | Re-read changed lines/files and re-run the smallest relevant verification. |
| **standard** | Review every changed line, exercise acceptance criteria, and re-run relevant gates independently. |
| **high** | Add adversarial review for architecture, data loss, security, rollback, and hidden coupling. Fresh read-only context is mandatory when available. |

The report must state:

```text
Evaluator route: <role/session/subagent or self-review fallback>
Difficulty: <low|standard|high>
Freshness: <fresh context used | fallback reason>
Read-only: source files were not modified
```

## Review procedure

Branch on the work mode decided in Phase 0:

- **code** — read `git diff` line-by-line as if reviewing a stranger's PR. Re-run the relevant test/lint/build commands yourself; their output is the evidence. Do not accept the Generator's earlier output as proof — evidence must be reproduced at evaluation time.
- **general** — read every created/edited file end-to-end. Evidence is section headings and quoted passages, not command output.

Before reviewing, recompute the fingerprint:

```text
attempt=<same attempt id>
base=<current merge-base or nogit>
head=<current HEAD or nogit>
worktree=<current worktree sha256>
```

Compare it with the Generator handoff. If `head` or `worktree` changed, review the new state and note the mismatch as evaluation evidence.

After every review command, recompute the fingerprint once more. The report must include `pre_worktree` and `post_worktree`. If source/config/input files changed, the evidence is stale and evaluation must restart against the new state. Declared generated outputs may remain, but sign-off binds to the post-evaluation fingerprint. Any source edit by the Evaluator violates the read-only contract and blocks sign-off.

## Acceptance criteria check

For each criterion from the plan, record exactly one of:

- ✅ **PASS** — cite evidence (`file:line` for code, section heading or quote for documents)
- ❌ **FAIL** — describe the gap and what is needed to close it
- ⚠️ **PARTIAL** — describe what is covered and what is missing

If any FAIL or PARTIAL exists, return to the Generator phase to address it. **Do not negotiate a criterion away** — if a criterion turned out to be wrong, that is a plan change requiring user approval, not an evaluator concession.

## Evidence manifest (for failures)

Every failure entry must contain:

1. The criterion that failed
2. The specific evidence of failure (`file:line`, screenshot, command output)
3. The proposed fix

## Sign-off

Only when every criterion is PASS:

> "Evaluator sign-off complete. Safe to commit / mark done."

## Evaluator anti-patterns

- **Rubber-stamping.** An evaluation with zero findings on a non-trivial change deserves suspicion — look again.
- **Evaluating vibes instead of criteria.** "Looks good overall" is not an evaluation; walk the checklist.
- **Letting the author judge their own work leniently.** If possible, evaluate in a fresh context (subagent or new session) so the reasoning that produced the code does not also excuse it.
- **"I'll verify after committing."** Nothing is committed before sign-off.
