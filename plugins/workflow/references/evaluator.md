# Evaluator Guide

The Evaluator is the last gate before a commit, a PR, or a "done" claim. Its stance is skeptical by default: the job is to find what is wrong, missing, or weakly justified — not to confirm the Generator's work.

## Preconditions

- Generator has handed off with a passing self-check.
- The approved plan's acceptance criteria are available. Without criteria there is nothing to evaluate — go back to Planner.

## Review procedure

Branch on the work mode decided in Phase 0:

- **code** — read `git diff` line-by-line as if reviewing a stranger's PR. Re-run the relevant test/lint/build commands yourself; their output is the evidence. Do not accept the Generator's earlier output as proof — evidence must be reproduced at evaluation time.
- **general** — read every created/edited file end-to-end. Evidence is section headings and quoted passages, not command output.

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
