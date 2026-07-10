---
name: monthtoken
description: Show current month's Claude Code token usage with daily breakdown via ccusage. Use when the user runs /monthtoken or asks about monthly token usage.
---

# Monthtoken

Run `ccusage` to display this month's Claude Code token usage with a daily breakdown.

## Usage

```
/monthtoken
```

## What It Does

Runs ccusage for the current month (from the 1st of this month to today) with per-model breakdown.

## Process

### Step 1: Compute month start

Use today's date to determine the first day of the current month in `YYYYMMDD` format.

Example: today is 2026-05-15 → `--since 20260501`

### Step 2: Run ccusage

```bash
npx ccusage@latest monthly --since <YYYYMM01> --breakdown
```

Run with a long timeout (npx may need to download the package on first run).

### Step 3: Show output

Display the raw ccusage output to the user. Do not summarize or reformat — the table is the deliverable.

## Rules

- Always recompute the month start from today's date — do not hardcode.
- Use `npx ccusage@latest` so the user always gets the latest version (no install required).
