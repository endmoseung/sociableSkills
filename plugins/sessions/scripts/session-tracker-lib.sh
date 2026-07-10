#!/usr/bin/env bash
# Shared helpers for session-tracker. Source, don't execute.

# Note: functions below are written to be safe under callers that use `set -e`.
# Risky operations (jq, mv, mktemp) are guarded with explicit fallbacks so a
# transient failure does not crash the caller. Pick return codes per-function.

ST_DIR="${ST_DIR:-$HOME/.claude/session-tracker}"
ST_REGISTRY="$ST_DIR/registry.json"
ST_BRANCHES_DIR="$ST_DIR/branches"
ST_LOG="$ST_DIR/hook.log"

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

st_ensure_registry() {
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

st_prune_dead_sessions() {
  # Remove sessions whose pid is missing/invalid or no longer alive.
  # Collect dead sids in the parent shell (process substitution) to avoid a
  # subshell-loop race, then do ONE jq pass and atomic mv. Returns 0 on
  # failure so callers under `set -e` don't crash.
  st_ensure_registry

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
    return 0
  fi

  # Build JSON array of dead sids
  local dead_json
  dead_json="$(printf '%s\n' "${dead_sids[@]}" | jq -R . | jq -s .)" || {
    st_log "st_prune_dead_sessions: failed to build dead_json"
    return 0
  }

  local tmp
  tmp="$(mktemp "$ST_REGISTRY.XXXXXX" 2>/dev/null)" || {
    st_log "st_prune_dead_sessions: mktemp failed"
    return 0
  }

  jq --argjson dead "$dead_json" '
    reduce $dead[] as $sid (.; del(.sessions[$sid]))
  ' "$ST_REGISTRY" > "$tmp" || {
    st_log "st_prune_dead_sessions: jq del failed"
    rm -f "$tmp" 2>/dev/null || true
    return 0
  }

  mv "$tmp" "$ST_REGISTRY" || {
    st_log "st_prune_dead_sessions: mv $tmp -> $ST_REGISTRY failed"
    rm -f "$tmp" 2>/dev/null || true
    return 0
  }
}
