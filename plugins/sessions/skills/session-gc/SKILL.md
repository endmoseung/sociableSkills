---
name: session-gc
description: List GC-candidate branches (merged via PR / merged locally / stale-local with 7d idle) with delete commands. Never executes deletion. Trigger on "/session-gc", "브랜치 정리 후보", "GC 후보 보여줘".
---

# /session-gc — Branch GC Candidates

List branches in the current repo that look safe to delete. Never executes anything destructive — only prints `git branch -d ...` commands for the user to copy.

## GC Rule (from design spec)

A branch is a candidate iff **all** of:

1. Not held by any live session in the registry.
2. Not the default branch.
3. One of:
   - **merged via PR** — `gh pr list --head <branch> --state merged` returns a result. **Idle filter waived.**
   - **merged locally** — `git branch --merged <default>` includes it. **Idle filter waived.**
   - **stale-local** — ahead-of-default count is 0 AND last commit ≥ 7 days ago.

The PR-merged check is the primary signal for squash-merge repos. Without `gh`, the heuristic degrades to local-only signals and will miss most squash-merged branches.

## Procedure

Run this single shell block and print its output verbatim:

```bash
bash <<'SCRIPT'
source "${CLAUDE_PLUGIN_ROOT}/scripts/session-tracker-lib.sh"
st_prune_dead_sessions

repo_root="$(git rev-parse --show-toplevel 2>/dev/null)"
if [ -z "$repo_root" ]; then
  echo "not in a git repo"
  exit 0
fi

repo="$(basename "$repo_root")"
default_branch="$(git -C "$repo_root" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|origin/||')"
default_branch="${default_branch:-main}"

echo "🗑  GC CANDIDATES (repo: $repo, base: $default_branch)"
if ! command -v gh >/dev/null 2>&1; then
  echo "  # (gh not installed — squash-merged branches will not be detected)"
fi

held_branches="$(jq -r --arg repo "$repo" '.sessions[] | select(.repo == $repo) | .branch' ~/.claude/session-tracker/registry.json 2>/dev/null | sort -u)"
merged_local="$(git -C "$repo_root" branch --merged "$default_branch" | sed 's/^[* ] //' | grep -vE "^($default_branch)$" || true)"
now_epoch="$(date +%s)"

count_file="$(mktemp)"
echo 0 > "$count_file"

git -C "$repo_root" for-each-ref --format='%(refname:short) %(committerdate:unix)' refs/heads/ | while read -r br ts; do
  [ "$br" = "$default_branch" ] && continue
  echo "$held_branches" | grep -qx "$br" && continue
  age_days=$(( (now_epoch - ts) / 86400 ))

  merge_reason=""
  if command -v gh >/dev/null 2>&1; then
    pr_num="$(gh pr list --head "$br" --state merged --json number --limit 1 2>/dev/null | jq -r '.[0].number // empty')"
    if [ -n "$pr_num" ]; then
      merge_reason="merged via PR #${pr_num} (${age_days}d since last commit)"
    fi
  fi
  if [ -z "$merge_reason" ] && (echo "$merged_local" | grep -qx "  *$br" || echo "$merged_local" | grep -qx "$br"); then
    merge_reason="merged into $default_branch locally (${age_days}d since last commit)"
  fi

  if [ -n "$merge_reason" ]; then
    printf "  %s\n    reason: %s\n    cmd:    git -C %s branch -d %s\n" "$br" "$merge_reason" "$repo_root" "$br"
    n=$(cat "$count_file"); echo $((n+1)) > "$count_file"
    continue
  fi

  # Stale-local path: require ahead=0 AND age >= 7d
  ahead="$(git -C "$repo_root" rev-list --count "$default_branch..$br" 2>/dev/null)"
  if [ "$ahead" = "0" ] && [ "$age_days" -ge 7 ]; then
    printf "  %s\n    reason: no commits ahead of %s, %sd idle\n    cmd:    git -C %s branch -d %s\n" "$br" "$default_branch" "$age_days" "$repo_root" "$br"
    n=$(cat "$count_file"); echo $((n+1)) > "$count_file"
  fi
done

total=$(cat "$count_file")
rm -f "$count_file"
echo "# ${total} candidate(s). Run a 'cmd:' line above to delete (uses safe -d, will refuse if unmerged)."
SCRIPT
```

## Output formatting

- Print the script's stdout verbatim inside a fenced code block.
- Do not execute any of the `cmd:` lines automatically. They are for the user to copy.
- Safe-delete (`-d`) refuses to delete branches Git considers unmerged. If a `cmd:` errors with "not fully merged", investigate before forcing.
