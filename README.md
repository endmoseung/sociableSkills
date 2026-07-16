# sociableSkills

Battle-tested Claude Code skills from months of daily heavy use — packaged as a plugin marketplace so you install only the bundles you need.

Sibling project of [sociableWiki](https://github.com/endmoseung/sociableWiki) (public knowledge base with a bundled MCP server). sociableWiki publishes the *knowledge*; sociableSkills publishes the *tools*.

## Install

```bash
claude plugin marketplace add endmoseung/sociableSkills
```

Then install the plugins you want:

```bash
claude plugin install korean-quality@sociable-skills
```

## Plugins

| Plugin | Skills | What it does | Prerequisites |
|---|---|---|---|
| **korean-quality** | `awesome-korean`, `korean-natural`, `korean-quality-gate` | Catches and fixes English-calque ("translationese") Korean in AI output. A pattern-based script gate plus an LLM self-review pass — run it before shipping any human-facing Korean text. | Python 3 |
| **workflow** | `realwork`, `worth-it`, `verify`, `think`, `handoff` | Disciplined task workflow: role+difficulty routed Planner→Generator→fresh read-only Evaluator loop, a "is this even worth doing?" decision audit, fingerprinted verification evidence before claiming done, deliberate-reasoning prompts, and session handoff notes. | — |
| **research** | `ultraresearch`, `research-doc`, `research-dashboard`, `persona-builder` | Deep research harnesses: wave-based multi-agent research with claim verification, repo/URL deep analysis, visual HTML dashboards, and evidence-based persona role-play. | [last30days](https://github.com/mvanhorn/last30days-skill) (optional, for dashboards) |
| **sessions** | `sessions`, `session-gc`, `session-note` | Multi-session ops for parallel Claude Code work: a live dashboard of who's holding which branch, per-branch notes, and stale-branch GC candidates. Bundles its own tracker scripts. | — |
| **tokens** | `monthtoken`, `tokenreport` | Token usage visibility: monthly breakdown via ccusage, and a visual HTML report built from your local session logs. | Node (npx), Python 3 |
| **wiki** | `getwiki`, `setwiki`, `learn`, `getHarness`, `llm-watch`, `write` | A self-filling personal wiki loop: search your markdown notes, save new knowledge through an approval-gated decision tree, capture reusable session patterns, track the LLM landscape, and rewrite drafts in your own voice. | [@tobilu/qmd](https://github.com/tobi/qmd) (`npm i -g @tobilu/qmd`); degrades to ripgrep without it |
| **review** | `code-review-split` | Reviews large pull requests by dependency cluster, then independently verifies findings before producing or posting comments. | GitHub CLI for GitHub PRs; an agent runtime with parallel workers |

Most skill bodies are written in Korean because they grew out of daily use by a
Korean-speaking developer. Skills intended as cross-language public workflows may use
English. Frontmatter descriptions are always in English.

## Why these exist

Each skill here survived real daily use — they were not written for this repo. The recurring themes:

- **Evidence before claims.** `verify` and `realwork` refuse "done" without command output plus attempt/base/head/worktree fingerprints attached.
- **Gates, not vibes.** `korean-quality-gate` turns "does this Korean read naturally?" into a mechanical PASS/FAIL.
- **Decisions are work too.** `worth-it` audits whether a thing should be built before any code exists.
- **Knowledge compounds.** The `wiki` loop makes an agent leave behind what it learned, in a place the next session can search.

## License

MIT
