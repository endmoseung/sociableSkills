#!/usr/bin/env bash
# UserPromptSubmit hook: upsert current session into registry.json.
# Must never block: any error logs and exits 0.

set +e
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/session-tracker-lib.sh"

main() {
  local payload sid cwd_in
  payload="$(cat 2>/dev/null)"
  sid="$(printf '%s' "$payload" | jq -r '.session_id // empty' 2>/dev/null)"
  cwd_in="$(printf '%s' "$payload" | jq -r '.cwd // empty' 2>/dev/null)"
  [ -z "$sid" ] && { st_log "skip: no session_id from stdin"; return 0; }

  local cwd
  cwd="${cwd_in:-$(pwd)}"
  local repo_root branch
  { read -r repo_root; read -r branch; } < <(git -C "$cwd" rev-parse --show-toplevel --abbrev-ref HEAD 2>/dev/null)
  [ -z "$repo_root" ] && { st_log "skip: $cwd not a git repo"; return 0; }
  [ -z "$branch" ] && { st_log "skip: no branch in $repo_root"; return 0; }

  local repo
  repo="$(basename "$repo_root")"

  # tab / pid: if you run multiple Claude Code sessions in parallel through a
  # terminal multiplexer that exports these env vars, they identify the tab and
  # the long-lived session process. Otherwise fall back to this hook's parent
  # process (usually the Claude Code process itself), which liveness-pruning
  # can check with kill -0.
  local tab="${CMUX_TAB_ID:-}"
  local pid="${CMUX_CLAUDE_PID:-$PPID}"
  [[ "$pid" =~ ^[1-9][0-9]*$ ]] || pid="$$"
  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  if ! st_acquire_registry_lock "update"; then
    return 0
  fi
  st_ensure_registry_unlocked

  local tmp
  tmp="$(mktemp "$ST_REGISTRY.XXXXXX")" || { st_log "mktemp failed"; st_release_registry_lock; return 0; }

  jq \
    --arg sid "$sid" \
    --arg tab "$tab" \
    --argjson pid "$pid" \
    --arg cwd "$cwd" \
    --arg repo "$repo" \
    --arg branch "$branch" \
    --arg now "$now" \
    '
    .sessions[$sid] = (
      (.sessions[$sid] // {started_at: $now})
      + {
        tab_id: $tab,
        pid: $pid,
        cwd: $cwd,
        repo: $repo,
        branch: $branch,
        last_seen: $now
      }
    )
    ' "$ST_REGISTRY" > "$tmp" 2>>"$ST_LOG" || { st_log "jq failed"; rm -f "$tmp"; st_release_registry_lock; return 0; }

  mv "$tmp" "$ST_REGISTRY" || st_log "mv failed"
  st_release_registry_lock
  return 0
}

main
exit 0
