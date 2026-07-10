---
name: tokenreport
description: Build a visual HTML report of Claude Code token usage for a month — daily bar chart + cost/token stats + "why was this day expensive" cards (which repo/folder sessions ran in, model split). Use when the user runs /tokenreport or asks for a token usage report, daily usage graph, or a "왜 많이 썼는지" breakdown. For a quick raw table only, use the simpler `monthtoken` skill instead.
---

# tokenreport

Generate a self-contained HTML dashboard of Claude Code token usage for a given month.

Two data sources, joined by date:
1. **ccusage** `daily --json` — cost / tokens per day, per model
2. **~/.claude/projects/*.jsonl logs** — which repo/folder each day's sessions ran in (metadata only: timestamp, cwd, sessionId, gitBranch — never message bodies)

The "why was this day expensive" analysis is **project/model metadata only** — it shows *where* the tokens went (which repos, how many sessions, model split), not *what* the work was. It never reads conversation contents.

## Usage

```
/tokenreport            # current month
/tokenreport 202605     # specific month (YYYYMM)
```

## Process

### Step 1 — Resolve the month

- No argument → current month from today's date, as `YYYYMM` (e.g. today 2026-06-02 → `202606`).
- Argument given → use it verbatim. Compute `<YYYYMM01>` for the `--since` flag.
- Never hardcode — always derive from today's date when no arg.

### Step 2 — Pull ccusage daily JSON

```bash
npx ccusage@latest daily --since <YYYYMM01> --json > /tmp/cc_<YYYYMM>.json
```

Run with a long timeout (npx may download the package on first run). This needs network access.

### Step 3 — Build the HTML report

```bash
python3 ${CLAUDE_PLUGIN_ROOT}/scripts/report.py <YYYYMM> /tmp/cc_<YYYYMM>.json <output-path>.html
```

The output path is up to the user — `~/Documents/token-report-<YYYYMM>.html` is a reasonable example default, but use whatever folder the user prefers. The script joins ccusage costs with the project-session log aggregation and writes a self-contained HTML (no external CSS/JS). It prints the output path on success.

### Step 4 — Verify before handing to the user

Do NOT make the user the first visual judge. Confirm the HTML is sound:
- Parse the file and check: stat cards have non-zero values, daily rows exist, TOP cards rendered, `<script`/`<link` absent (self-contained).
- If `npx ccusage` errored or returned empty `daily`, stop and report — don't ship a blank report.

### Step 5 — Open it

Open the generated HTML in the user's browser (e.g. `open <output-path>.html` on macOS).

### Step 6 — (Optional) Note it down

If the user keeps a personal note system, offer to record a short markdown pointer: month, total cost, total tokens, TOP 3 days with their main project + model split. The HTML is the artifact; the markdown is the searchable index pointer. Skip this step if the user has no such system.

## Rules

- **Always recompute the month** from today's date when no arg — never hardcode.
- **ccusage is live** — re-running mid-day shows higher numbers than an earlier run. That's correct, not a bug. The current/today's figures keep climbing as the session burns tokens.
- **Metadata only** for the "why" analysis. Don't read conversation bodies. The report explicitly states "어디서 썼는지는 정확, 무슨 작업인지는 프로젝트명 기반 추정".
- **Self-contained HTML** — the script inlines all CSS. Don't add external dependencies.
- For a bare raw-table view with no HTML/analysis, defer to the `monthtoken` skill.
