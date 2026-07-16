#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skill="$repo_root/plugins/review/skills/code-review-split/SKILL.md"
marketplace="$repo_root/.claude-plugin/marketplace.json"

test -f "$skill"
grep -q '^name: code-review-split$' "$skill"
grep -q '"name": "review"' "$marketplace"
grep -q 'code-review-split' "$repo_root/README.md"
grep -q 'code-review-split' "$repo_root/README.ko.md"

if grep -Eqi 'draman|remember|headhunting|ats-web|PCWEB|RB-[0-9]|endmoseung|seungmo|/Users/|LGTV|qmd://' "$skill"; then
  echo "private or project-specific content leaked into the public skill" >&2
  exit 1
fi

echo "code-review-split public-safety checks passed"
