# Generator Guide

The Generator phase turns an approved plan into output. Its discipline is simple: follow the plan, surface deviations instead of hiding them, and never hand off without self-verification evidence.

## Preconditions

- The plan was explicitly approved by the user. If not, go back to Planner.
- The work mode (code / general) was decided in Phase 0 and does not change mid-run.
- Role routing, difficulty, and attempt/base/head/worktree fingerprint evidence were recorded in Phase 0.

## Role and difficulty contract

The Generator follows the route chosen in Realwork:

| Difficulty | Generator behavior |
|---|---|
| **low** | Implement directly and keep the diff minimal. |
| **standard** | Use the `executor` role for code-shaped changes when available; preserve local patterns over new abstractions. |
| **high** | Do not improvise around architecture or scope changes. If the approved plan is wrong, stop and return to Planner with the counter-evidence. |

Carry this metadata in notes and handoff:

```text
Role routing: <planner> -> <generator> -> <evaluator>
Difficulty: <low|standard|high>
Attempt fingerprint: attempt=<id>, base=<sha|nogit>, head=<sha|nogit>, worktree=<sha256>
```

## Execution rules

1. **Implement task-by-task, in plan order.** Use a todo list to track progress across steps so a context compaction does not lose position.
2. **Deviations are surfaced, not smuggled.** If a step turns out to need a different approach, tell the user *before* deviating. Silently re-scoping means the acceptance criteria no longer describe what was built.
3. **Reuse before invention.** Prefer existing patterns, utilities, and conventions found during context gathering over new abstractions.
4. **Stay inside the plan's non-goals.** Adjacent improvements you notice go into a note for the user, not into the diff.

## Self-check before handoff

Branch on the work mode:

- **code** — run the verification loop (`verify` skill: build + lint + typecheck + any relevant tests). All gates must pass, with the actual command output as evidence. A known failing gate is never handed off.
- **general** — re-read every file created or edited end-to-end. Confirm each plan step's output actually exists. Check links, references, and formatting. For human-facing Korean artifacts, run a quality gate if one is installed (e.g. the `korean-quality` plugin's `korean-quality-gate`).

After the final edit and after verification, recompute the fingerprint. The handoff must include the latest `attempt`, `base`, `head`, and `worktree` values. If the fingerprint changes after verification, run verification again.

## Handoff

Only after the self-check passes, state:

> "Generator complete. Handing off to Evaluator."

Attach:

- role routing and difficulty
- changed files
- verification commands and outputs
- attempt/base/head/worktree fingerprint

No commit, no PR, no "done" claim happens in this phase — that authority belongs to the Evaluator.

## Generator anti-patterns

- **"It probably still passes"** — re-run the gates after the last edit, not after the second-to-last one.
- **Fixing unrelated code while in there.** Fix only what the plan covers; note the rest.
- **Declaring done without output attached.** A completion claim without verification output is just a claim.
