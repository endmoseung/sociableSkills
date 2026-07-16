# sessions

Track parallel Claude Code sessions — a live dashboard, per-branch notes, and safe branch GC candidates. Designed for workflows where several Claude Code sessions run side by side (different repos, worktrees, or terminal tabs).

## Skills

| Command | What it does |
|---------|--------------|
| `/sessions` | Dashboard: live sessions across all repos, per-branch status of the current repo (ahead/behind, PR state, last note), and GC candidates. |
| `/session-gc` | Lists branches that look safe to delete (merged via PR, merged locally, or stale). Prints `git branch -d` commands only — never deletes anything itself. |
| `/session-note <text>` | Appends a timestamped one-liner to the current repo+branch's note file. Notes show up in the `/sessions` dashboard. |

## How session tracking works

A `UserPromptSubmit` hook (`scripts/session-tracker-update.sh`) upserts the current session (repo, branch, cwd, pid, last-seen time) into a registry at `~/.claude/session-tracker/registry.json`. The dashboard prunes entries whose process is no longer alive.

### Hook setup

The plugin ships the hook in `hooks/hooks.json`, so installing the plugin registers it automatically — no manual setup needed.

If you prefer to manage hooks yourself (or have plugin hooks disabled), add this to your `~/.claude/settings.json`, pointing at wherever the plugin is installed:

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash /path/to/plugins/sessions/scripts/session-tracker-update.sh"
          }
        ]
      }
    ]
  }
}
```

The hook is fail-safe: it never blocks a prompt — on any error it logs to `~/.claude/session-tracker/hook.log` and exits 0.

Registry writes use macOS `shlock` when available. `shlock` claims the PID lock file with `link(2)`, validates stale owners, and avoids the stale-reaper race that a hand-rolled `mkdir` lock can introduce. On systems without `shlock`, the hook falls back to a non-reaping `mkdir` lock directory: a crash may leave that fallback lock stale, but later mutations fail open rather than deleting a possibly live lock. Both backends retry a small bounded number of times (`ST_LOCK_ATTEMPTS`, default `6`, sleeping `ST_LOCK_SLEEP_SECONDS`, default `0.05`) and log skipped mutations instead of blocking the prompt.

### Multiplexer integration (optional)

If your terminal multiplexer exports `CMUX_TAB_ID` / `CMUX_CLAUDE_PID`, the registry records the tab id and uses the long-lived session process for liveness checks. Without them, the hook falls back to its parent process (usually the Claude Code process itself).

## Requirements

- `jq` (registry read/write)
- `git`
- `gh` (optional — enables PR-merge detection for GC; without it, squash-merged branches are missed)
