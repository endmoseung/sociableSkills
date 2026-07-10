---
name: learn
description: Extract reusable patterns from the current session and save them to the personal wiki via setwiki. Run at the end of any session where a non-obvious pattern, fix, or decision emerged. Trigger — "/learn", "세션 정리", "패턴 저장", "배운거 저장해".
---

# Learn

Extract reusable knowledge from the current session and persist it to the personal
wiki (root: `$QMD_WIKI_ROOT` — if unset, ask the user). Prevents the same problem
from being solved twice.

## Usage

```
/learn
```

## When to Use

Run at the end of a session when ANY of these occurred:
- A non-obvious bug was found and fixed (root cause wasn't immediately clear)
- A new pattern was established (component structure, hook shape, API integration)
- A tool/config issue was resolved after investigation
- A decision was made between multiple viable options (with reasoning)
- A wrong approach was tried first, then corrected

Do NOT run for:
- Routine feature implementation with no surprises
- Simple lookups or questions
- Work under 10 minutes

## Process

### Step 1: Scan the session

Review the conversation and identify extractable knowledge:

```
For each significant event in the session:
  - What was the problem or question?
  - What was tried first (if anything failed)?
  - What was the final solution or decision?
  - Why does this matter for future sessions?
  - Would a future Claude session hit the same issue without this knowledge?
```

### Step 2: Classify each item

The paths below are a recommended example layout — map to the folders the user's
wiki actually has.

| Type | Save to (example) |
|------|-------------------|
| Bug fix with non-obvious root cause | `projects/<project>/` |
| New component/hook pattern | `projects/<project>/` |
| Tool setup or config resolution | `tools/` |
| Team workflow decision | `workflows/` |
| Architecture or design decision | `projects/<project>/` |
| Cross-project reusable pattern | wiki root (or `shared/`) |

### Step 3: Filter — only save if reuse value is high

Before writing, ask:
- "Will a future session hit this exact situation again?" → If yes, save
- "Is this already in the wiki?" → Use the `getwiki` skill to check by keywords
  (falls back to `rg` under `$QMD_WIKI_ROOT` when `qmd` is not installed)
- "Is this derivable from reading the code?" → If yes, skip (code is the doc)

### Step 4: Write wiki document(s)

For each item that passes the filter:

```markdown
---
name: <descriptive name>
description: <one-line: what problem this solves or what pattern this captures>
type: project | tool | workflow
---

# <Title>

## Problem
<What situation triggers this>

## Solution / Pattern
<The concrete answer — code snippet, command, decision>

## Why
<The non-obvious reason this is the right approach>

## Anti-pattern (if applicable)
<What NOT to do and why>
```

### Step 5: Index via setwiki

After writing each document, hand it to the `setwiki` skill — it places the file (if
not already in a fixed location) and runs the indexing (`qmd update && qmd embed`)
itself. Do not call `qmd update` by hand. (Without `qmd` installed, setwiki skips
indexing and only verifies the file.)

### Step 6: Report to user

```
## Session Learning Report

### Saved (N items)
- `qmd://projects/my-app/foo.md` — what it captures

### Skipped (N items)
- "X" — already in the wiki / derivable from code / too trivial

### Nothing to save
(if session had no reusable knowledge)
```

## Rules

- One document per distinct topic (no batching unrelated items)
- Write in one consistent language across the wiki (English recommended for
  searchability — follow the wiki's own convention if it has one)
- Never save session-specific state (in-progress work, current branch, etc.)
- Never duplicate existing wiki content — update instead
- If unsure whether to save: apply the "future session" test above
