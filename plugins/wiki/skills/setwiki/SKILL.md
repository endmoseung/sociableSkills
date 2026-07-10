---
name: setwiki
description: Approval-gated write / update / archive for a personal markdown wiki via the qmd CLI. Use when the user says setwiki, "/setwiki", "저장해", "반영해", "qmd에 추가해", "wiki에 넣어", "어디에 넣지", "wiki에서 빼/archive". The canonical layer-placement authority for both humans and any automated ingest job. Trigger — "/setwiki <content or review request>".
---

# setwiki

First read this plugin's shared contract: `${CLAUDE_PLUGIN_ROOT}/references/wiki-base.md`
(wiki root, the Q0–Q4 layer decision tree, frontmatter, note-quality bar, post-write
verification). The wiki root is `$QMD_WIKI_ROOT` — if unset, ask the user for their
wiki root before writing anything. This is the **schema** any automated ingest job
calls too — same dedupe/domain rules.

Core principle: **save the durable delta, not the raw transcript.**

Three modes — pick by what the user asked:

---

## Mode A — review-only (default when no write verb)

Triggers: "검토해", "저장 가치 봐줘", "반영할지 봐줘", or a source URL/text with no
explicit write verb.

Do NOT write any file. Run the placement reasoning and report:
- **저장 가치** — durable? or throwaway?
- **중복 / 차이** — `qmd query "<topic>"` first; is there an owner page already?
- **추천 저장 위치** — the Q0–Q4 verdict (work/ vs shared/{ai-native,dev,principles}, path)
- **추천 내용 형태** — what shape the note should take
- **승인하면 실행할 작업** — the exact write you'd do on approval

---

## Mode B — write-approved

Triggers: "진행해", "반영해", "저장해", "qmd에 추가해", "wiki에 넣어", "맥락에 추가하자".
If ambiguous between A and B, ask one minimal clarifying question.

Workflow:
1. **Identify source identity** — URL/title/date/author, local file path, or
   conversation insight.
2. **Search existing wiki first** — `qmd query "<topic>"`. If `qmd` is not installed,
   fall back to `rg` under `$QMD_WIKI_ROOT`. (anti-theater gate: dedupe is the #1
   rule — "collect everything = collect nothing.")
3. **Decide via the wiki-base Q0–Q4 tree** (folder names there are a recommended
   example — map to the user's actual structure): update an existing owner page
   (integrate, Karpathy-style) > create a new durable note > inbox folder if truly
   unclear.
4. **Write the smallest durable delta.** Filename `<slug>-YYYY-MM-DD.md`. New notes get
   the full frontmatter (closed `domain` vocab from the wiki's convention file).
5. **Cite** sources / paths.
6. **Verify** (per wiki-base): read back the file → targeted search →
   `qmd update && qmd embed` (embed when new docs added; skip indexing if `qmd` is
   missing) → optional `qmd search "<term>"`.
7. **Report:** created / updated / skipped / source identity / verification / caveats.

Never overwrite conflicting knowledge silently. Never save raw transcript dumps.

Optional: if the note body is human-facing Korean and the `korean-quality` plugin is
installed, run its quality gate on the body before saving.

---

## Mode C — archive

Triggers: "wiki에서 빼", "archive 해", "이거 obsolete야".

Move a now-obsolete doc to an archive folder (e.g. `archive/`) — reversible, never
`rm`. (If the user runs an age-based archiving cron, this mode is its manual
counterpart.)

Before moving, run a **pruning graph check**: `grep -rn "<doc-slug>" "$QMD_WIKI_ROOT"`
to see who wikilinks/cites it. If it's heavily referenced, archiving breaks those
links — surface that and fix the citations first, or reconsider. Then move to the
archive folder and `qmd update`.

---

## Relationship to automation (optional)

- An **ingest cron**, if the user builds one, should call this skill's Mode B (Q0–Q4)
  to file synthesized notes.
- An age-based archiving cron, if present, is the automated counterpart of Mode C.
