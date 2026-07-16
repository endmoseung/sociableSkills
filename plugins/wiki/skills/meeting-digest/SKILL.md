---
name: meeting-digest
description: Use when meeting notes, minutes, or a transcript contain decisions that should update a personal or team wiki without storing the raw conversation.
---

# Digest Meeting Decisions into a Wiki

Extract only durable decisions from meeting material and pass them to `setwiki`.
Discussion, speaker-by-speaker summaries, and raw transcripts are source material, not
wiki content.

## Decision test

Save an item only when the meeting settled at least one of these:

- priority or sequence,
- scope inclusion or exclusion,
- ownership or responsibility,
- deadline or milestone,
- policy, constraint, or accepted trade-off,
- research evidence that changed an existing decision.

Do not save an action item without a settled decision, an opinion without agreement, or
information that was merely presented.

## Workflow

1. Read the entire input. Accept pasted text or a readable notes/transcript file.
2. Extract candidate decisions with:

   ```text
   Decision:
   Rationale: stated in the source, or "not stated"
   Affects: topic, project, policy, or existing document
   Evidence: short paraphrase with speaker or timestamp when available
   ```

3. Mark disputed, conditional, or unclear candidates as `NEEDS_CONFIRMATION`. Ask the
   user before treating them as decisions.
4. Use `getwiki` to find the existing owner document for each confirmed decision.
5. Detect conflicts. Never overwrite an earlier decision silently; show old and new
   positions and ask whether the new meeting supersedes the old one.
6. Batch confirmed decisions by destination document and hand them to `setwiki`.
   `setwiki` owns placement, approval, editing, deduplication, and indexing.
7. Report saved, skipped, conflicting, and unresolved items separately.

## Output

```markdown
## Meeting digest

### Confirmed decisions
- [decision] → [owner document or proposed destination]

### Needs confirmation
- [candidate] — [what remains unclear]

### Skipped
- [item] — action only / discussion only / duplicate / no durable change
```

If the meeting contains no confirmed decision, report that result and write nothing.

## Guardrails

- Never invent rationale or agreement.
- Never store the raw transcript through this skill.
- Never equate “someone said” with “the group decided.”
- Never create a new page when an existing owner document should be updated.
- Never bypass `setwiki` for writes or indexing.
