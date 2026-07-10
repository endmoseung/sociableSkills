---
name: session-note
description: Append a timestamped note to the current repo+branch's session log. Trigger on "/session-note <text>", "세션 노트", "브랜치 메모 남겨".
---

# /session-note — Append a Branch Note

Appends a timestamped one-liner to the per-branch note file under `~/.claude/session-tracker/branches/`. The note is keyed by current repo + current git branch. The `/sessions` dashboard surfaces these notes per branch.

## Procedure

1. Capture the text the user supplied after `/session-note ` (everything after the command name). This is the note body.
2. Pipe that text into the bash block below via **stdin** (one line). Do NOT interpolate the text into the script source — stdin keeps it shell-injection-safe.

Example invocation pattern:

```
printf '%s\n' "<user's note text>" | bash <<'SCRIPT'
...the block below...
SCRIPT
```

3. Print the script's stdout verbatim to the user.

## Script

```bash
source "${CLAUDE_PLUGIN_ROOT}/scripts/session-tracker-lib.sh"

read -r text
[ -z "$text" ] && { echo "usage: /session-note <text>"; exit 1; }

repo_root="$(git rev-parse --show-toplevel 2>/dev/null)"
[ -z "$repo_root" ] && { echo "not in a git repo"; exit 1; }

repo="$(basename "$repo_root")"
branch="$(git -C "$repo_root" rev-parse --abbrev-ref HEAD)"

st_ensure_branches_dir
path="$(st_branch_note_path "$repo" "$branch")"

if [ ! -f "$path" ]; then
  printf "# %s / %s\n\n" "$repo" "$branch" > "$path"
fi

printf -- '- %s %s\n' "$(date -u +%Y-%m-%dT%H:%MZ)" "$text" >> "$path"

echo "noted on $repo / $branch"
tail -1 "$path"
```

## Notes

- Timestamps are UTC, minute-precision (ISO 8601 with `Z` suffix).
- The note file is created on first use with a `# <repo> / <branch>` header.
- If the current directory is not a git repo, the script exits with `not in a git repo`.
- If no text is provided, the script exits with `usage: /session-note <text>`.
