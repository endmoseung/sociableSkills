---
name: getwiki
description: Read-only retrieval from a personal markdown wiki via the qmd CLI. Use when the user says getwiki, "/getwiki", "wiki에서 찾아", "qmd에서 찾아봐", "기존 맥락 찾아봐", or wants to retrieve/synthesize durable knowledge from their wiki. Trigger — "/getwiki <query>".
---

# getwiki

First read this plugin's shared contract: `${CLAUDE_PLUGIN_ROOT}/references/wiki-base.md`
(wiki root, report style, layer routing, verification). The wiki root is
`$QMD_WIKI_ROOT` — if unset, ask the user for their wiki root before searching.

**Hard rule: read-only.** Do NOT create, modify, delete, move, or re-index wiki files.
If the user actually wants to save something, that's `setwiki` — switch.

## Workflow

1. Resolve the query.
2. Retrieve — thin wrapper over QMD search, don't reimplement it:
   - Default (concepts): `qmd query "<user's question>"` (hybrid search + rerank).
   - Exact keywords: `qmd search "<terms>"`.
   - Known file path: `qmd get <path>`.
3. Read the top 1–5 relevant pages.
4. If the `qmd` CLI is missing or fails, fall back to direct file search (`rg`, `find`)
   under `$QMD_WIKI_ROOT`. Never say the wiki is empty just because the CLI errored.
5. Answer in this shape (user's language, conclusion first):
   - **Conclusion**
   - **Source docs** — cite as `qmd://relative/path.md`
   - **What the wiki says**
   - **Inference / needs verification** (clearly separated from grounded facts)
   - **Next action**

For a non-developer asking in plain language, translate their ask into the query for
them — never make them learn the CLI.

## Evidence-aware retrieval (stratify, don't re-weight)

`qmd` owns the relevance score (rerank) — you do NOT change it. Instead, after retrieval
use each doc's `evidence:` frontmatter (`paper` · `benchmark` · `practitioner` · `mixed`
· `none`) to decide WHICH hits to read and HOW to present them. Pick the lens from the
question:

| Question intent | Lens |
|---|---|
| Needs hard numbers (thresholds, cost, "how much", a decision riding on a figure) | Read `paper`/`benchmark` hits first; treat `practitioner` numbers as provisional. If no paper-grade hit exists, say so — don't pass a blog estimate off as measured. |
| Asks for patterns / how-to / methodology (qualitative) | Evidence grade is mostly irrelevant — rank by concept fit. Don't filter out `none`; that's where most patterns live. |
| Mixed / unstated (the common case) | Retrieve across grades, then **stratify the answer**: separate "measured (paper/benchmark): …" from "practitioner estimate: …". Never blend a blog's 2–3K guess with an arXiv-measured figure as if equal. |

To slice by grade: `qmd search "evidence: paper"`, or grep `qmd query` results for the
field. Always state the grade of any number you report, e.g. "(paper)" or "(practitioner
— estimate)". A number with no stated grade is a number you haven't vetted.

## Search priorities (recommended example structure)

If the wiki follows the recommended layout, search in this order — adapt to whatever
folders the user's wiki actually has:

`00_index/` · `10_principles/` · `20_workflows/` · `40_patterns/` ·
`shared/ai-native/` · `shared/dev/` · `shared/principles/` · `work/` ·
`80_references/` · `meta/` · `90_inbox/`.
