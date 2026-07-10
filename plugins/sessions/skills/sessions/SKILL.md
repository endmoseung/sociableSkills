---
name: sessions
description: Show a dashboard of live Claude Code sessions across repos, per-branch status of the current repo, and GC candidates. Useful when running multiple Claude Code sessions in parallel. Trigger on "/sessions", "세션 대시보드", "지금 어느 세션이 뭐 잡고있어".
---

# /sessions — Live Session Dashboard

Display three sections in order: live sessions across all repos, per-branch status of the current repo, and GC candidates.

## Procedure

Run this single shell block and print its output verbatim (it produces a human-readable terminal table):

```bash
bash <<'SCRIPT'
source "${CLAUDE_PLUGIN_ROOT}/scripts/session-tracker-lib.sh"
st_prune_dead_sessions

# --- LIVE SESSIONS ---
echo "🟢 LIVE SESSIONS"
printf "%-10s  %-12s  %-25s  %-32s  %s\n" "session" "tab" "repo" "branch" "last seen"
jq -r '.sessions | to_entries[] | [.key[0:8], (.value.tab_id // "-")[0:8], .value.repo, .value.branch, .value.last_seen] | @tsv' \
  ~/.claude/session-tracker/registry.json \
  | awk -F'\t' '{ printf "%-10s  %-12s  %-25s  %-32s  %s\n", $1, $2, $3, $4, $5 }'
echo

# --- BRANCHES (current repo) ---
repo_root="$(git rev-parse --show-toplevel 2>/dev/null)"
if [ -n "$repo_root" ]; then
  repo="$(basename "$repo_root")"
  default_branch="$(git -C "$repo_root" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|origin/||')"
  default_branch="${default_branch:-main}"
  echo "📋 BRANCHES (current repo: $repo, base: $default_branch)"
  printf "%-40s  %5s  %6s  %-6s  %-13s  %s\n" "branch" "ahead" "behind" "PR" "last commit" "note"

  git -C "$repo_root" for-each-ref --format='%(refname:short)' refs/heads/ | while read -r br; do
    [ "$br" = "$default_branch" ] && continue
    counts="$(git -C "$repo_root" rev-list --left-right --count "$default_branch...$br" 2>/dev/null)"
    behind="$(echo "$counts" | awk '{print $1}')"
    ahead="$(echo "$counts" | awk '{print $2}')"
    last="$(git -C "$repo_root" log -1 --format='%cr' "$br" 2>/dev/null)"
    pr="-"
    if command -v gh >/dev/null 2>&1; then
      pr_json="$(gh -R "$(git -C "$repo_root" config --get remote.origin.url | sed -E 's#.*[:/]([^/]+/[^/.]+)(\.git)?$#\1#')" pr list --head "$br" --state all --json number,state --limit 1 2>/dev/null)"
      pr_num="$(echo "$pr_json" | jq -r '.[0].number // empty')"
      pr_state="$(echo "$pr_json" | jq -r '.[0].state // empty')"
      if [ -n "$pr_num" ]; then
        case "$pr_state" in
          MERGED) pr="#${pr_num}✓" ;;
          OPEN)   pr="#${pr_num}" ;;
          CLOSED) pr="#${pr_num}✗" ;;
        esac
      fi
    else
      pr="?"
    fi
    note_path="$(st_branch_note_path "$repo" "$br")"
    note="-"
    [ -f "$note_path" ] && note="$(tail -1 "$note_path" | sed 's/^- *[0-9TZ:-]* *//' | cut -c1-40)"
    marker=" "
    [ "$br" = "$(git -C "$repo_root" rev-parse --abbrev-ref HEAD)" ] && marker="*"
    printf "%s %-38s  %5s  %6s  %-6s  %-13s  %s\n" "$marker" "$br" "$ahead" "$behind" "$pr" "$last" "$note"
  done
  echo
fi

# --- GC CANDIDATES ---
if [ -n "$repo_root" ]; then
  echo "🗑  GC CANDIDATES"
  held_branches="$(jq -r --arg repo "$repo" '.sessions[] | select(.repo == $repo) | .branch' ~/.claude/session-tracker/registry.json | sort -u)"
  merged_local="$(git -C "$repo_root" branch --merged "$default_branch" | sed 's/^[* ] //' | grep -vE "^($default_branch)$" || true)"
  if ! command -v gh >/dev/null 2>&1; then
    echo "  # (gh not installed — squash-merged branches will not be detected)"
  fi
  now_epoch="$(date +%s)"
  git -C "$repo_root" for-each-ref --format='%(refname:short) %(committerdate:unix)' refs/heads/ | while read -r br ts; do
    [ "$br" = "$default_branch" ] && continue
    echo "$held_branches" | grep -qx "$br" && continue
    age_days=$(( (now_epoch - ts) / 86400 ))
    merge_reason=""
    if command -v gh >/dev/null 2>&1; then
      pr_num="$(gh pr list --head "$br" --state merged --json number --limit 1 2>/dev/null | jq -r '.[0].number // empty')"
      if [ -n "$pr_num" ]; then
        merge_reason="merged via PR #${pr_num}"
      fi
    fi
    if [ -z "$merge_reason" ] && (echo "$merged_local" | grep -qx "  *$br" || echo "$merged_local" | grep -qx "$br"); then
      merge_reason="merged into $default_branch (local)"
    fi
    if [ -n "$merge_reason" ]; then
      printf "  %s  (%s, %sd since last commit)\n     → git -C %s branch -d %s\n" "$br" "$merge_reason" "$age_days" "$repo_root" "$br"
      continue
    fi
    # Stale-local path: no merge signal — require 0 ahead AND age >= 7d
    ahead="$(git -C "$repo_root" rev-list --count "$default_branch..$br" 2>/dev/null)"
    if [ "$ahead" = "0" ] && [ "$age_days" -ge 7 ]; then
      printf "  %s  (no commits ahead, %sd idle)\n     → git -C %s branch -d %s\n" "$br" "$age_days" "$repo_root" "$br"
    fi
  done
fi
SCRIPT
```

## Output formatting

- If LIVE SESSIONS is empty, print "(none)" under the header.
- If not inside a git repo, skip BRANCHES and GC sections and print "(not in a git repo — branch view skipped)" once.
- Do not embellish the output. Print the script's stdout as-is inside a fenced code block.

## Prerequisite

The dashboard reads `~/.claude/session-tracker/registry.json`, which is kept up to date by this plugin's `UserPromptSubmit` hook (see the plugin README). Without the hook, the LIVE SESSIONS section will be empty; the BRANCHES and GC sections still work.
