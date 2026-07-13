---
name: realwork
description: Force the full Planner → Generator → Evaluator workflow for non-trivial tasks. Picks a work mode (code vs general) once in Phase 0 and branches every later phase on it — code mode verifies with build/lint/typecheck evidence, general mode verifies by re-reading (plus an optional Korean quality gate). Gathers context, drafts a plan, waits for explicit approval, generates, then evaluates skeptically. Use whenever the user invokes /realwork, says "제대로", "풀 워크플로우", "realwork", or starts work that must not skip phases.
---

# Realwork

This skill enforces the **Planner → Generator → Evaluator** loop end-to-end so no phase gets skipped — including context gathering, plan approval gate, and post-implementation evaluation.

## When to use

- User invokes `/realwork`
- User says "제대로 하자", "풀 워크플로우로", "realwork", "진짜 작업"
- A task is non-trivial: design/architecture, multi-file changes, document synthesis, refactors, anything that benefits from explicit planning
- User explicitly asks to enforce plan → generate → evaluate

## Core principle

**No phase may be skipped, even when the user later says "just do it quickly".** If the user pushes to skip, remind them this skill exists precisely to enforce the workflow.

---

## Phase 0 — Context Gathering (MANDATORY before Phase 1)

Before drafting any plan, gather context. Do not skip even if the task feels familiar.

### Step 0.1 — Restate the task

Write back to the user one sentence: "이번 작업은 X를 Y하는 것으로 이해했습니다." This catches misalignment early.

### Step 0.1b — Decide the work mode (분기 판정)

Decide once, here, which mode this run is in. Every later phase branches on this single decision instead of re-deciding per step.

| Mode | When | What changes downstream |
|---|---|---|
| **code** | The output is source code — implementation, bugfix, refactor, config that ships. Touches `.ts/.tsx/.js/.py/...` or build/CI files. | Phase 2 self-check runs the `verify` skill (build + lint + typecheck). Phase 3 reviews `git diff` line-by-line and runs the relevant test/lint commands as evidence. |
| **general** | The output is a document, plan, research synthesis, policy, decision log, message — anything not compiled or run. | Phase 2 self-check re-reads every file and checks links/refs/format (한국어 산출물은 `korean-quality` 플러그인이 설치돼 있으면 `korean-quality-gate`로 검증). Phase 3 reads each file end-to-end; evidence is section/quote citations, not command output. |

State the mode to the user in one line: `작업 모드: code` 또는 `작업 모드: general`.

Ambiguous cases (a task that ships both code and a doc — e.g. "구현하고 정책 문서도 갱신") → **split into two runs**, or ask which mode leads. Do not run one phase half in each mode.

### Step 0.1c — Route by role and difficulty

Decide the difficulty once after the mode decision. This determines how much specialist routing and evaluator independence are required.

| Difficulty | Use when | Generator route | Evaluator route |
|---|---|---|---|
| **low** | Single file, reversible, obvious acceptance criteria, low blast radius | Main agent or `executor` if already active | Fresh self-review is acceptable if no fresh role/subagent is available |
| **standard** | Multi-step, multi-file, user-facing behavior, or any code change with meaningful risk | `executor` for code; `writer` or main agent for general docs | Fresh `verifier`/Evaluator context whenever available; source-read-only |
| **high** | Architecture, security, migrations, broad refactor, ambiguous scope, or high-stakes claims | `architect` for plan review, then `executor` | Fresh `verifier` or critic-style Evaluator is mandatory when tooling exists; source-read-only |

Record this in the plan:

```text
Role routing: <planner route> -> <generator route> -> <evaluator route>
Difficulty: <low|standard|high> - <why>
```

Do not use `worker` outside an active team/swarm session.

### Step 0.1d — Create attempt fingerprint evidence

Every run gets an immutable `attempt_id` plus a recomputable repository-state snapshot before planning. Include the attempt and latest snapshot in the plan, Generator handoff, Evaluator report, and `verify` report.

```bash
attempt_id="$(date -u +%Y%m%dT%H%M%SZ)"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  base_ref="$(git merge-base HEAD @{upstream} 2>/dev/null || git rev-parse HEAD)"
  head_ref="$(git rev-parse HEAD)"
  worktree_fp="$(
    {
      git status --porcelain=v1 -z
      git diff --binary
      git diff --cached --binary
      git ls-files --others --exclude-standard -z |
        while IFS= read -r -d '' file; do
          printf 'untracked\0%s\0' "$file"
          shasum -a 256 -- "$file"
        done
    } | shasum -a 256 | awk '{print $1}'
  )"
else
  base_ref=nogit
  head_ref=nogit
  worktree_fp="$(python3 - <<'PY'
import hashlib, os
root = os.path.abspath(os.environ.get("REALWORK_ARTIFACT_ROOT", "."))
skip = {".git", "node_modules", ".venv", "__pycache__"}
h = hashlib.sha256()
for current, dirs, files in os.walk(root, topdown=True, followlinks=False):
    dirs[:] = sorted(d for d in dirs if d not in skip)
    for name in sorted(files):
        path = os.path.join(current, name)
        rel = os.path.relpath(path, root).encode()
        h.update(rel + b"\0")
        if os.path.islink(path):
            h.update(b"link\0" + os.readlink(path).encode() + b"\0")
            continue
        with open(path, "rb") as artifact:
            for chunk in iter(lambda: artifact.read(1024 * 1024), b""):
                h.update(chunk)
print(h.hexdigest())
PY
)"
fi
printf 'attempt=%s\nbase=%s\nhead=%s\nworktree=%s\n' "$attempt_id" "$base_ref" "$head_ref" "$worktree_fp"
```

If the directory is not a git repository, set `base=head=nogit` and fingerprint the available artifact list instead. The point is traceability: the Evaluator must know exactly which worktree state was checked.

### Step 0.2 — Personal notes search (optional)

If a personal note system is available (a wiki, a notes CLI, a searchable knowledge base), search it at least twice with different keyword angles relevant to the task. Examples:
- Task domain keywords (e.g., "design system tokens", "payment service conventions")
- Convention/standard keywords (e.g., "component conventions", "documentation structure")

Read every result whose title or snippet plausibly relates to the task. Do not skim — actually Read them. If no note system exists, skip this step and say so in the context summary.

### Step 0.3 — File/codebase context

Branch on the Step 0.1b mode:
- **code** — identify all directly relevant files (Explore agent for breadth, Read for depth). Note existing patterns/utilities to reuse before proposing new code.
- **general** — list every source document the output must integrate (회의록·기존 문서·정책 등).

### Step 0.4 — Load workflow guides

Load all three bundled workflow guides into context:
- `${CLAUDE_PLUGIN_ROOT}/references/planner.md`
- `${CLAUDE_PLUGIN_ROOT}/references/generator.md`
- `${CLAUDE_PLUGIN_ROOT}/references/evaluator.md`

### Step 0.5 — Context summary

Output a brief context summary to the user:
```
## Context gathered
- Task understanding: <one line>
- Notes reviewed: <list, or "no note system">
- Files/sources identified: <list>
- Open questions: <list, or "none">
```

If there are open questions, **ask them now via AskUserQuestion** before entering Phase 1. Audit the premises first — a plan built on an unverified assumption is invalid.

---

## Phase 1 — Planner

Follow `references/planner.md`.

### Step 1.1 — EnterPlanMode

Call `EnterPlanMode`. From this point, write no code and make no file edits.

### Step 1.2 — Draft the plan

The plan must include:

1. **Goal** — what outcome this delivers, in one sentence
2. **Non-goals** — what is explicitly out of scope
3. **Approach** — chosen strategy + one specific condition under which this approach is wrong (mandatory counter-hypothesis)
4. **Steps** — ordered, concrete tasks. Each step names files/sections it touches
5. **Acceptance criteria** — checklist the Evaluator will verify, each item independently testable
6. **Risks / unknowns** — anything that could go wrong, marked `[hypothesis]` where applicable

### Step 1.3 — Present and wait

Present the plan via `ExitPlanMode`. **Wait for explicit user approval.** Do not interpret silence, "ok", or "그래" as approval to skip details — confirm "이 계획대로 진행할까요?" if ambiguous.

If the user requests changes: revise the plan and present again. Loop until explicit approval.

---

## Phase 2 — Generator

Enter only after explicit plan approval.

### Step 2.1 — Load generator guide

Confirm `${CLAUDE_PLUGIN_ROOT}/references/generator.md` is in context. Re-read if compacted out.

Pass the Phase 0 metadata to Generator:

- work mode
- role routing
- difficulty
- attempt/base/head/worktree fingerprint

### Step 2.2 — Implement task-by-task

Follow the approved plan steps in order. Use TodoWrite to track progress across steps.

For each step:
- Implement the change
- Note any deviation from plan — if a step needs to change, surface it to the user before deviating, do not silently re-scope

### Step 2.3 — Self-check

Branch on the Step 0.1b mode:
- **code** — invoke the `verify` skill (build + lint + typecheck). Confirm it passes before handoff.
- **general** — re-read every file created/edited, confirm each plan step's output exists, check links/references/formatting. 한국어 산출물은 `korean-quality` 플러그인이 설치돼 있으면 `korean-quality-gate`를 돌려 PASS를 확인한다 (없으면 직접 소리 내어 읽는 자체 검수로 대신한다).

### Step 2.4 — Handoff statement

Include the current fingerprint evidence with the handoff. If the worktree fingerprint changed after verification, re-run verification before handing off.

> "Generator complete. Handing off to Evaluator."

---

## Phase 3 — Evaluator

Enter only after Generator handoff. **No commit, no "done" claim, no PR creation before this phase passes.**

### Step 3.1 — Load evaluator guide

Confirm `${CLAUDE_PLUGIN_ROOT}/references/evaluator.md` is in context.

Start from a fresh context whenever the environment supports it: a verifier role prompt, read-only subagent, or fresh session. The Evaluator must not edit source files, update docs, stage changes, commit, or "fix while reviewing." If it finds a gap, it returns findings to Generator.

### Step 3.2 — Skeptical review

Branch on the Step 0.1b mode:
- **code** — `git diff` and read every changed line as if reviewing someone else's PR. Run the relevant test/lint commands; their output is the evidence.
- **general** — read every created/edited file end-to-end. Evidence is section/quote citations.

Stance: skeptic. Find what's wrong, missing, or weakly justified.

Before reviewing, recompute the attempt fingerprint and compare it with the Generator handoff. If `head` or `worktree` changed, the Evaluator must say so and review the new state, not stale evidence.

### Step 3.3 — Acceptance criteria check

For each criterion from the plan:
- ✅ PASS — cite evidence (file:line for code, section heading for docs)
- ❌ FAIL — describe the gap and what's needed to close it
- ⚠️ PARTIAL — describe what's covered and what's missing

If any FAIL or PARTIAL exists, return to Generator (Phase 2) to address. Do not negotiate the criterion away.

### Step 3.4 — Evidence manifest

For failures, the manifest must contain:
- The criterion that failed
- The specific evidence of failure (file:line, screenshot, command output)
- The proposed fix

### Step 3.5 — Final sign-off

Only when all criteria PASS:
> "Evaluator sign-off complete. Safe to commit / mark done."

---

## Rules

- **Never skip a phase**, even when the user asks. Politely refuse and offer to fast-track within the workflow instead.
- **Never lead Phase 1 with agreement.** Challenge weak premises, surface trade-offs proactively — the default stance is skeptic.
- **Wait for explicit approval** between phases. Ambiguous "ok" is not approval.
- **Use TodoWrite** to track phase progress across the session so a compaction does not lose where we are.
- **If user invokes /realwork mid-task**, restart from Phase 0 — do not retrofit prior work into a fake plan.

## Anti-patterns to refuse

- "Plan is obvious, skip Phase 1" → No. Even obvious plans get one written so Phase 3 has criteria to check against.
- "Just do Phase 2, I'll review at the end" → That collapses Phase 1 and 3 into a single hope. Refuse.
- "Mark it done, I'll verify later" → No commit without Phase 3.
