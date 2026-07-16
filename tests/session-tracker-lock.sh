#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

command -v jq >/dev/null 2>&1 || {
  echo "SKIP: jq not found"
  exit 0
}

tmp_root="$(mktemp -d)"
holder_pid=""
cleanup() {
  [ -z "$holder_pid" ] || kill "$holder_pid" 2>/dev/null || true
  rm -rf "$tmp_root"
}
trap cleanup EXIT

export ST_DIR="$tmp_root/session-tracker"
export ST_LOCK_ATTEMPTS=1
export ST_LOCK_SLEEP_SECONDS=0

source "$ROOT/plugins/sessions/scripts/session-tracker-lib.sh"

# Given: a clean registry directory.
# When: the registry lock is acquired and released.
# Then: the active backend's lock appears and is removed.
st_acquire_registry_lock "test-acquire"
if [ "$ST_LOCK_BACKEND" = "shlock" ]; then
  [ -f "$ST_LOCK_PATH" ]
else
  [ -d "$ST_LOCK_DIR" ]
fi
st_release_registry_lock
[ ! -e "$ST_LOCK_PATH" ]
[ ! -d "$ST_LOCK_DIR" ]

# Given: a live process owns the lock.
# When: acquisition exhausts the bounded retry budget.
# Then: it fails open without deleting the live lock.
sleep 30 &
holder_pid=$!
if command -v shlock >/dev/null 2>&1; then
  shlock -f "$ST_LOCK_PATH" -p "$holder_pid"
else
  mkdir -p "$ST_LOCK_DIR"
fi
if st_acquire_registry_lock "test-busy"; then
  echo "expected busy lock acquisition to fail open" >&2
  exit 1
fi
if command -v shlock >/dev/null 2>&1; then
  [ "$(cat "$ST_LOCK_PATH")" = "$holder_pid" ]
  rm -f "$ST_LOCK_PATH"
else
  [ -d "$ST_LOCK_DIR" ]
  rmdir "$ST_LOCK_DIR"
fi
kill "$holder_pid" 2>/dev/null || true
wait "$holder_pid" 2>/dev/null || true
holder_pid=""

# Given: a git repository and many simultaneous session updates.
# When: hooks race on one registry.
# Then: every successful writer remains in the final JSON without lost updates.
repo="$tmp_root/repo"
git init -q "$repo"
git -C "$repo" config user.email "test@example.com"
git -C "$repo" config user.name "Test User"
printf 'demo\n' > "$repo/README.md"
git -C "$repo" add README.md
git -C "$repo" commit -q -m init

writers=40
for i in $(seq 1 "$writers"); do
  payload="$(jq -nc --arg sid "session-$i" --arg cwd "$repo" '{session_id:$sid, cwd:$cwd}')"
  printf '%s\n' "$payload" |
    ST_DIR="$ST_DIR" ST_LOCK_ATTEMPTS=400 ST_LOCK_SLEEP_SECONDS=0.01 \
      bash "$ROOT/plugins/sessions/scripts/session-tracker-update.sh" &
done
wait
jq -e --argjson expected "$writers" '.sessions | length == $expected' "$ST_REGISTRY" >/dev/null

# Given: the lock is free.
# When: one more hook runs.
# Then: it writes the expected session metadata.
payload="$(jq -nc --arg cwd "$repo" '{session_id:"locked-session", cwd:$cwd}')"
printf '%s\n' "$payload" |
  ST_DIR="$ST_DIR" ST_LOCK_ATTEMPTS=10 ST_LOCK_SLEEP_SECONDS=0.01 \
    bash "$ROOT/plugins/sessions/scripts/session-tracker-update.sh"
jq -e '.sessions["locked-session"].repo == "repo"' "$ST_REGISTRY" >/dev/null

echo "session-tracker-lock: PASS"
