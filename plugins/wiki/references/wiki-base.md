# Wiki Base — shared operating contract

Shared contract for `getwiki` (read) and `setwiki` (write/archive). Every skill in
this plugin reads this file first. It defines the wiki root, report style, layer
routing, note-quality bar, and post-write verification.

## Wiki root

The wiki root comes from the environment variable **`QMD_WIKI_ROOT`** (example
default: `~/wiki`). If the variable is not set, **ask the user where their wiki
lives** before reading or writing anything — never guess a path.

Layers (Karpathy LLM-wiki model): `sources/` (raw, immutable dumps) → `work/` +
`shared/` (synthesized wiki) → these skills are the **schema** (placement rules).
If the wiki keeps a convention file (e.g. `shared/README.md`), that file is the
source of truth for folder and frontmatter conventions.

## Core model — never confuse the two

- **getwiki** = read-only retrieval, synthesis, citation. NEVER writes files.
- **setwiki** = approval-gated write / update / archive. Searches first, writes the
  smallest durable delta, then verifies.

## QMD CLI (prerequisite)

The open-source **`@tobilu/qmd`** package (`npm install -g @tobilu/qmd`,
github.com/tobi/qmd) — a local markdown hybrid-search CLI. Call it plainly:
`qmd query "..."`, `qmd search "..."`, `qmd get <path>`, `qmd update`, `qmd embed`.

**Fallback:** if `qmd` is not installed or errors, fall back to direct file search
(`rg`, `find`) under `$QMD_WIKI_ROOT`, and skip the indexing steps. Never report the
wiki as empty just because the CLI is missing.

## Report style

- Answer in the user's language; concise, conclusion first.
- Cite concrete paths as `qmd://<relative/path.md>` (or `[wiki: relative/path.md]`).
- Separate wiki-grounded facts from inference.

## Layer routing — the `set` decision tree

The folder names below (`work/`, `shared/ai-native`, `shared/dev`,
`shared/principles`, `meta/`, `90_inbox/`) are a **recommended example structure**,
not a mandate — map them onto whatever top-level split the user's wiki actually
uses. The *questions* are the durable part. Stop at the first rule that fires.

### Q0 — raw or synthesized?
- **Raw** (un-digested dump) → belongs in `sources/`. If the wiki has no `sources/`
  layer, do NOT hand-file raw material — digest it into a synthesized note
  (continue below) or hold it.
- **Synthesized** (digested into prose with a point) → continue ↓.

### Q1 — work/ or shared/?
- Ask: *"Does this need company/project-specific context to make sense?"*
- **Tiebreaker (decisive):** if the knowledge is **portable** — usable at a different
  job even though learned here — it goes to **shared/**, regardless of origin.
  `work/` is ONLY for company-specific decisions/context/snapshots that would be
  meaningless elsewhere.
  - "React pattern I used at work" → portable → **shared/dev/**
  - "Why our product chose a sidebar over a top nav" → company-specific → **work/<project>/**
- work/ → pick the existing project subfolder.
- shared/ → continue to Q2.

### Q2 — which shared/ subfolder? (the document's essence, 3-way)
| If its essence is… | → | Test |
|--------------------|---|------|
| can't exist without AI | `shared/ai-native/` | "remove AI and it's meaningless" |
| tech that stands alone | `shared/dev/` | "true even with no AI involved" |
| a judgment / how-to-decide | `shared/principles/` | "it's methodology, not a fact" |

If two seem to fit: AI-dependent wins → `ai-native/`; else AI-independent tech →
`dev/`; a value-judgment overrides both → `principles/`. Do NOT create a new
subfolder for one doc (PARA: no empty containers) — the topic axis is `domain:`,
not a folder.

(wiki/meta operations → `meta/`. Unclear and can't decide → an inbox folder such as
`90_inbox/`.)

### Q3 — frontmatter (closed `domain` vocabulary)
```yaml
---
title: <human title>
domain: <ONE value from the wiki's allowed list — do NOT coin a new one inline>
depth: reference | deep-dive | quick-note
status: fresh | evergreen | stale
source: manual | research | cron-ingest
evidence: paper | benchmark | practitioner | mixed | none   # quantitative-grounding grade — see below
date: YYYY-MM-DD
relates: [slugs]   # optional
---
```
If no allowed `domain` fits, ADD the value to the wiki's convention file first, then
use it. Read that convention file when unsure — it is the single source of truth.
(If the wiki has no convention file yet, propose creating one.)

**`evidence` — grade by the WEAKEST quantitative claim, against sources you actually fetched.**
Never upgrade a number to `paper`/`benchmark` unless you opened the measuring source —
a blog *citing* a paper is still `practitioner` unless you fetched the paper itself.
- `paper` — peer-reviewed/arXiv paper measured it (arXiv ID/DOI + N + result table).
- `benchmark` — public benchmark/leaderboard/first-party measurement (not a paper).
- `practitioner` — blog/dev.to/HN/experience estimate, no measurement.
- `mixed` — blends the above (distinguish per-number in `## Sources`).
- `none` — no quantitative claim (qualitative pattern/concept only).
When in doubt, grade DOWN.

## Note quality contract

Prefer: durable workflow · prompt/checklist/template · source-backed field signal ·
decision rule · failure case + verification lesson · compact synthesis with links.

Avoid: raw chat logs · one-off status updates · duplicate concept pages ·
overclaiming weak signals.

## Post-write verification (setwiki only)

1. Read back every written file.
2. Run a targeted file search to confirm it landed.
3. Re-index (skip if `qmd` is not installed):
   ```bash
   qmd update
   qmd embed   # when new documents were added
   ```
4. Optionally confirm retrievability: `qmd search "<key term>" -n 5`.

Report: created / updated / skipped / verification / caveats.
