#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skill="$repo_root/plugins/wiki/skills/meeting-digest/SKILL.md"

test -f "$skill"
grep -q '^name: meeting-digest$' "$skill"
grep -q 'meeting-digest' "$repo_root/README.md"
grep -q 'meeting-digest' "$repo_root/README.ko.md"
grep -q 'setwiki' "$skill"

if grep -Eqi 'draman|remember|headhunting|ats|PCWEB|RB-[0-9]|endmoseung|seungmo|/Users/|Clova' "$skill"; then
  echo "private, regional, or project-specific content leaked into meeting-digest" >&2
  exit 1
fi

echo "meeting-digest public-safety checks passed"
