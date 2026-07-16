#!/usr/bin/env bash
# Shared helpers for session-tracker. Source, don't execute.

# Note: functions below are written to be safe under callers that use `set -e`.
# Risky operations (jq, mv, mktemp) are guarded with explicit fallbacks so a
# transient failure does not crash the caller. Pick return codes per-function.

ST_DIR="${ST_DIR:-$HOME/.claude/session-tracker}"
ST_REGISTRY="$ST_DIR/registry.json"
ST_BRANCHES_DIR="$ST_DIR/branches"
ST_LOG="$ST_DIR/hook.log"
ST_LOCK_PATH="${ST_LOCK_PATH:-$ST_REGISTRY.lock}"
ST_LOCK_DIR="${ST_LOCK_DIR:-$ST_LOCK_PATH.d}"
ST_LOCK_ATTEMPTS="${ST_LOCK_ATTEMPTS:-6}"
ST_LOCK_SLEEP_SECONDS="${ST_LOCK_SLEEP_SECONDS:-0.05}"
ST_LOCK_HELD=0
ST_LOCK_BACKEND=""

st_log() {
  printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*" >> "$ST_LOG" 2>/dev/null || true
}

st_slug() {
  # Lowercase, replace / with -, strip non-[a-z0-9-]
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr '/' '-' | sed 's/[^a-z0-9-]//g'
}

st_branch_note_path() {
  local repo="$1" branch="$2"
  printf '%s/%s__%s.md' "$ST_BRANCHES_DIR" "$(st_slug "$repo")" "$(st_slug "$branch")"
}

st_ensure_branches_dir() {
  mkdir -p "$ST_BRANCHES_DIR" 2>/dev/null || true
}

st_acquire_registry_lock() {
  local label="${1:-registry}"
  local attempts="$ST_LOCK_ATTEMPTS"
  [[ "$attempts" =~ ^[1-9][0-9]*$ ]] || attempts=6

  mkdir -p "$ST_DIR" 2>/dev/null || {
    st_log "$label: mkdir $ST_DIR failed before lock; fail-open"
    return 1
  }

  local i
  for ((i = 1; i <= attempts; i++)); do
    if command -v shlock >/dev/null 2>&1; then
      # macOS shlock uses link(2) for the final claim and safely replaces only
      # locks whose PID is dead, avoiding mkdir stale-reaper TOCTOU races.
      if shlock -f "$ST_LOCK_PATH" -p "$$" >/dev/null 2>&1; then
        ST_LOCK_HELD=1
        ST_LOCK_BACKEND=shlock
        return 0
      fi
    elif mkdir "$ST_LOCK_DIR" 2>/dev/null; then
      # Portable fallback: never reap another process's directory. A crash may
      # leave a stale lock, but mutations fail open instead of risking lost updates.
      ST_LOCK_HELD=1
      ST_LOCK_BACKEND=mkdir
      return 0
    fi
    sleep "$ST_LOCK_SLEEP_SECONDS" 2>/dev/null || sleep 1
  done

  st_log "$label: registry lock busy after $attempts attempts; fail-open skip"
  return 1
}

st_release_registry_lock() {
  [ "$ST_LOCK_HELD" = "1" ] || return 0
  case "$ST_LOCK_BACKEND" in
    shlock)
      local owner_pid=""
      read -r owner_pid < "$ST_LOCK_PATH" 2>/dev/null || true
      if [ "$owner_pid" = "$$" ]; then
        rm -f "$ST_LOCK_PATH" 2>/dev/null || st_log "release: rm $ST_LOCK_PATH failed"
      else
        st_log "release: lock owner changed; refusing to remove $ST_LOCK_PATH"
      fi
      ;;
    mkdir)
      rmdir "$ST_LOCK_DIR" 2>/dev/null || st_log "release: rmdir $ST_LOCK_DIR failed"
      ;;
  esac
  ST_LOCK_HELD=0
  ST_LOCK_BACKEND=""
}

st_ensure_registry_unlocked() {
  # Recover from missing or corrupt registry by rewriting an empty one.
  # Atomic write: mktemp in same dir, then mv. Returns 0 even on failure
  # so callers running under `set -e` don't crash.
  if ! jq -e . "$ST_REGISTRY" >/dev/null 2>&1; then
    mkdir -p "$ST_DIR" 2>/dev/null || {
      st_log "st_ensure_registry: mkdir $ST_DIR failed"
      return 0
    }
    local tmp
    tmp="$(mktemp "$ST_REGISTRY.XXXXXX" 2>/dev/null)" || {
      st_log "st_ensure_registry: mktemp failed"
      return 0
    }
    printf '{"schema_version":1,"sessions":{}}\n' > "$tmp" || {
      st_log "st_ensure_registry: write to $tmp failed"
      rm -f "$tmp" 2>/dev/null || true
      return 0
    }
    mv "$tmp" "$ST_REGISTRY" || {
      st_log "st_ensure_registry: mv $tmp -> $ST_REGISTRY failed"
      rm -f "$tmp" 2>/dev/null || true
      return 0
    }
  fi
}

st_ensure_registry() {
  if ! st_acquire_registry_lock "ensure"; then
    return 0
  fi
  st_ensure_registry_unlocked
  st_release_registry_lock
}

st_prune_dead_sessions() {
  # Remove sessions whose pid is missing/invalid or no longer alive.
  # Collect dead sids in the parent shell (process substitution) to avoid a
  # subshell-loop race, then do ONE jq pass and atomic mv. Returns 0 on
  # failure so callers under `set -e` don't crash.
  if ! st_acquire_registry_lock "prune"; then
    return 0
  fi
  st_ensure_registry_unlocked

  local dead_sids=()
  local sid pid
  while IFS=$'\t' read -r sid pid; do
    [ -z "$sid" ] && continue
    if ! [[ "$pid" =~ ^[1-9][0-9]*$ ]]; then
      dead_sids+=("$sid")
      continue
    fi
    if ! kill -0 "$pid" 2>/dev/null; then
      dead_sids+=("$sid")
    fi
  done < <(jq -r '.sessions | to_entries[] | "\(.key)\t\(.value.pid)"' "$ST_REGISTRY" 2>/dev/null)

  if [ "${#dead_sids[@]}" -eq 0 ]; then
    st_release_registry_lock
    return 0
  fi

  # Build JSON array of dead sids
  local dead_json
  dead_json="$(printf '%s\n' "${dead_sids[@]}" | jq -R . | jq -s .)" || {
    st_log "st_prune_dead_sessions: failed to build dead_json"
    st_release_registry_lock
    return 0
  }

  local tmp
  tmp="$(mktemp "$ST_REGISTRY.XXXXXX" 2>/dev/null)" || {
    st_log "st_prune_dead_sessions: mktemp failed"
    st_release_registry_lock
    return 0
  }

  jq --argjson dead "$dead_json" '
    reduce $dead[] as $sid (.; del(.sessions[$sid]))
  ' "$ST_REGISTRY" > "$tmp" || {
    st_log "st_prune_dead_sessions: jq del failed"
    rm -f "$tmp" 2>/dev/null || true
    st_release_registry_lock
    return 0
  }

  mv "$tmp" "$ST_REGISTRY" || {
    st_log "st_prune_dead_sessions: mv $tmp -> $ST_REGISTRY failed"
    rm -f "$tmp" 2>/dev/null || true
    st_release_registry_lock
    return 0
  }
  st_release_registry_lock
}
