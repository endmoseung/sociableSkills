# Generator Guide

The Generator phase turns an approved plan into output. Its discipline is simple: follow the plan, surface deviations instead of hiding them, and never hand off without self-verification evidence.

## Preconditions

- The plan was explicitly approved by the user. If not, go back to Planner.
- The work mode (code / general) was decided in Phase 0 and does not change mid-run.

## Execution rules

1. **Implement task-by-task, in plan order.** Use a todo list to track progress across steps so a context compaction does not lose position.
2. **Deviations are surfaced, not smuggled.** If a step turns out to need a different approach, tell the user *before* deviating. Silently re-scoping means the acceptance criteria no longer describe what was built.
3. **Reuse before invention.** Prefer existing patterns, utilities, and conventions found during context gathering over new abstractions.
4. **Stay inside the plan's non-goals.** Adjacent improvements you notice go into a note for the user, not into the diff.

## Self-check before handoff

Branch on the work mode:

- **code** — run the verification loop (`verify` skill: build + lint + typecheck + any relevant tests). All gates must pass, with the actual command output as evidence. A known failing gate is never handed off.
- **general** — re-read every file created or edited end-to-end. Confirm each plan step's output actually exists. Check links, references, and formatting. For human-facing Korean artifacts, run a quality gate if one is installed (e.g. the `korean-quality` plugin's `korean-quality-gate`).

## Handoff

Only after the self-check passes, state:

> "Generator complete. Handing off to Evaluator."

No commit, no PR, no "done" claim happens in this phase — that authority belongs to the Evaluator.

## Generator anti-patterns

- **"It probably still passes"** — re-run the gates after the last edit, not after the second-to-last one.
- **Fixing unrelated code while in there.** Fix only what the plan covers; note the rest.
- **Declaring done without output attached.** A completion claim without verification output is just a claim.
