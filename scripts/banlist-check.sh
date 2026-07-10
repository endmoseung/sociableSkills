#!/usr/bin/env bash
# Confidentiality gate: fails (exit 1) if any company/internal identifier appears
# anywhere under the given path (default: repo root). Run per-plugin while building
# and once over the whole repo before every push.
set -euo pipefail

TARGET="${1:-$(cd "$(dirname "$0")/.." && pwd)}"

# Company names, internal products/repos, ticket prefixes, internal URLs, real names.
# NOTE: bare "remember" is NOT banned (common English word); its internal forms are.
BANLIST='dramancompany|드라마앤컴퍼니|리멤버|remember\.co|remember-web|ats-web|ats-docs|ats-server|ats-run|atsPers|headhunting-pro|RB-[0-9]|PCWEB|나인하이어|ninehire|그리팅|greeting|atlassian|kimseungmo|승모|박지은'

FAIL=0

HITS=$(grep -rinE "$BANLIST" "$TARGET" \
  --exclude-dir=.git --exclude-dir=node_modules \
  --exclude=banlist-check.sh || true)
if [ -n "$HITS" ]; then
  echo "$HITS"
  FAIL=1
fi

# "moseung" standalone is a personal machine username; "endmoseung" (the author's
# public GitHub handle) is allowed. Strip the allowed handle, then re-scan.
MOSEUNG_HITS=$(grep -rl "moseung" "$TARGET" \
  --exclude-dir=.git --exclude-dir=node_modules \
  --exclude=banlist-check.sh 2>/dev/null || true)
for f in $MOSEUNG_HITS; do
  LEFT=$(sed 's/endmoseung//g' "$f" | grep -in "moseung" || true)
  if [ -n "$LEFT" ]; then
    echo "$f: standalone 'moseung' found:"
    echo "$LEFT"
    FAIL=1
  fi
done

if [ "$FAIL" -eq 1 ]; then
  echo "BANLIST CHECK: FAIL"
  exit 1
fi
echo "BANLIST CHECK: PASS ($TARGET)"
