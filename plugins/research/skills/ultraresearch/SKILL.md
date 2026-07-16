---
name: ultraresearch
description: "Use when the user explicitly asks for ultraresearch, deep research, exhaustive research, or high-confidence investigation (트리거 — 'ultraresearch', '딥리서치', '깊게 조사', '끝까지 파봐', '정밀 조사'). Orchestrates budget-bounded research subagents in waves, optionally integrates the last30days plugin for recent social signal, expands material leads within risk-tier caps, verifies claims, and produces a cited synthesis."
---

# Ultraresearch

## Overview

Ultraresearch is a high-confidence research mode. It is not a normal web search and not a quick summary. It is an orchestration protocol: decompose the question into orthogonal axes, run multiple workers in parallel, force each worker to return new `EXPAND` leads, investigate those leads in additional waves, verify contested claims, and synthesize only what can be cited or proven.

Default agent behavior values efficiency. Ultraresearch intentionally flips that tradeoff: for this mode, under-exploration is the failure. Use it when a decision deserves extra cost: investment judgment, product opportunity selection, technical adoption, market sizing, competitive analysis, or an evergreen note worth keeping.

This version is wave-based and budget-bounded. Workers are spawned as parallel subagents via the Agent tool; the orchestrator keeps session artifacts as local files, optionally uses the `last30days` plugin for recent social signal, applies explicit fanout budgets by risk tier, and uses verification gates before final claims.

## When to Use

Use when the user says any of:

- `ultraresearch`
- `딥리서치`, `깊게 조사`, `끝까지 파봐`, `정밀 조사`
- `exhaustive research`, `deep research`, `ultra-precise investigation`
- high-stakes variants: “이거 투자/제품/기술 판단 내려줘”, “근거까지 확실히”, “보고서급으로”

Do not use for:

- simple factual questions
- routine debugging
- quick news summaries
- tasks where last-30-day social reaction alone answers the need
- anything requiring live external side effects beyond retrieval and local files

If the user asks “최근 사람들 반응”, “요즘 뭐라 함”, “시장 신호만 봐줘”, run `last30days` first if that plugin is installed. Escalate to ultraresearch only when the result contains strong leads that need deeper verification.

## First Line Contract

When actively running this skill, start the user-facing response with:

```text
ULTRARESEARCH MODE ENABLED!
```

If another active mode mandates a first line, print that mode's line first and this marker second.

## Core Decision Rule

Choose the lightest reliable path:

| User need | Tooling |
|---|---|
| Recent social/community signal | `last30days` (if the plugin is installed) |
| Official facts/current docs only | direct web/docs research |
| High-confidence decision | `ultraresearch` |
| Product/investment due diligence | `last30days` as attention layer + ultraresearch verification |
| Codebase archaeology | ultraresearch codebase axes + git history |

A useful pipeline for product/investment research:

```text
last30days -> identify attention / pain / catalyst leads
ultraresearch -> verify, expand, compare, decide
personal notes (optional) -> save durable reusable insight after approval
```

## Phase 0 - Scope, Axes, and Session Journal

Before spawning workers, write a short internal decomposition:

```text
Core question: <actual decision or information need>
Output needed: <answer | recommendation | report | durable note draft>
Time sensitivity: <current | evergreen | both>
last30days useful: <yes/no, why>
Verification likely: <yes/no, what could be tested>
Risk tier: <low | medium | high | critical>
Budget: <worker cap, wave cap, depth cap, time/source cap if the user supplied one>
Axes:
1. <axis> - <source territory / perspective / subsystem> - <why it matters>
2. ...
3. ...
```

### Risk tier and explicit budget

Pick a risk tier before designing axes. If the user supplies a budget, obey the stricter of the user budget and the tier cap. If the user explicitly asks to exceed a tier cap, record that budget in `PLAN.md` before spawning more workers.

| Risk tier | Use when | Default first wave | Total worker cap | Expansion wave cap | Depth cap |
|---|---|---:|---:|---:|---:|
| **low** | Reversible decision, low cost of being wrong, narrow repo/docs question | 2-3 axes | 4 workers | 1 wave | 2 |
| **medium** | Normal product/technical decision, moderate opportunity cost | 3-4 axes | 8 workers | 2 waves | 3 |
| **high** | Investment, security, legal/compliance-adjacent, broad architecture, public report | 4-5 axes | 12 workers | 3 waves | 4 |
| **critical** | User explicitly asks for exhaustive due diligence and accepts the cost | 5-6 axes | 18 workers unless user sets a lower cap | 4 waves | 5 |

Hard limits:

- Never exceed 6 concurrent workers.
- Never exceed the explicit user budget.
- If no budget is given, do not ask by default; use the tier cap and report open leads if the cap is exhausted.
- If a lead would require exceeding the cap, record it under "Open gaps / unresolved leads" instead of silently expanding.

Create a local session directory when the task is non-trivial:

```bash
mkdir -p .ultraresearch/$(date +%Y%m%d-%H%M%S)
```

Use `$SESSION_DIR` for:

- `PLAN.md` - core question, axes, intended worker wave
- `expansion-log.md` - every lead seen, opened, deduped, closed
- `wave-<N>-<axis>.md` - digest of each worker return
- `claim-ledger.md` - non-code claims and verification status
- `verify-<slug>.md` - executable checks and outputs
- `SYNTHESIS.md` - final cited synthesis

The orchestrator owns all files. Workers return text only; do not ask subagents to write shared artifacts.

## Axis Design

Good axes are concrete territories, not job titles.

Bad:

- “web researcher”
- “market analyst”
- “technical analyst”

Good:

- “official docs and release notes for API compatibility”
- “Reddit/HN/GitHub complaints from the last 30 days”
- “competitor pricing pages and changelog positioning”
- “codebase call chain and git history for auth/session behavior”
- “primary filings/datasets and explicit counter-search for valuation claim”

Budgeted first wave:

| Scope | Suggested axes |
|---|---|
| Narrow codebase question | 2-3 code axes unless risk tier requires more |
| Narrow web/current question | 3-4 web/docs axes |
| Product idea | last30days + competitor + buyer pain + feasibility |
| Investment/catalyst | recent attention + fundamentals + catalyst + risk/refutation |
| Full due diligence | 5-6 axes, then expansion waves within the recorded budget |

Subagent concurrency may be limited in your environment. If more than 3 axes are needed, run them in waves while preserving distinct ownership and staying under the total worker cap.

## Phase 1 - Saturation Wave

Spawn first-wave workers in parallel as subagents (Agent tool, one call per axis in a single message). Give each worker a self-contained prompt and tell it which tools to lean on.

Spawn only the axes allowed by the budget. If the axis list is larger than the first-wave cap, choose the highest-leverage axes first and record deferred axes in `expansion-log.md`.

Toolset routing:

| Axis type | Tools |
|---|---|
| Codebase/source files | Bash, Read, Grep, Glob |
| Web/docs/current facts | WebSearch, WebFetch |
| Browser-only/dynamic pages | browser automation tools if available (e.g. Playwright MCP) |
| Local notes | Read, Grep, plus your note system's search if available |
| Data/API verification | Bash, WebFetch, Read/Write |

Every worker prompt must contain this contract:

```text
TASK: Act as a research worker for AXIS: <specific axis>.
This is an explicit exhaustive-research assignment. Your default stop-when-answered behavior does not apply; search for both answers and further leads.
SCOPE: <what to cover and what complete means>.
BUDGET: <query/file/source/time cap for this worker; do not exceed it>.
PROTOCOL: <exact search/file/doc/repo strategy>.
Return: concise findings with citations or file:line evidence. Do not write files. End with this exact tail:

## EXPAND
- LEAD: <discovery not yet investigated> — WHY: <why it matters> — ANGLE: <next search>
- DEAD END: <lead explored to exhaustion>
```

If a worker has no leads, it must end with:

```text
## EXPAND
none — <one-line reason>
```

A worker response without `## EXPAND` is incomplete. Ask once for the missing tail before closing that lane.

## last30days Integration (optional)

`last30days` is a separately installable plugin (public marketplace). When installed and relevant, it is the attention layer, not the final authority.

Use it for:

- product idea validation
- recent pain points
- community sentiment
- social/news acceleration
- competitor mentions
- investment catalysts and retail attention

Do not use it as sole evidence for:

- legal, financial, medical, or investment claims
- precise market size
- official product capabilities
- security or compatibility guarantees

Recommended pattern:

1. Run or inspect `last30days` for the topic.
2. Extract 3-7 strong leads: communities, repeated complaints, competitor names, catalysts, contradictions.
3. Feed those leads into Phase 1 or Phase 2 axes.
4. Ground final claims with official docs, primary sources, code, datasets, or executed checks.

If `last30days` is not installed or source-limited, state that limitation in `SYNTHESIS.md` and continue with direct research.

## Phase 2 - Expand Until Convergence

After each worker returns:

1. Digest findings into `wave-<N>-<axis>.md`.
2. Copy the `## EXPAND` section verbatim into `expansion-log.md`.
3. Deduplicate against every prior lead.
4. Spawn expansion workers for unchecked leads that could change the answer.
5. Mark duplicates/dead ends explicitly.

Convergence rules:

- Run another expansion wave only when material unchecked leads remain and the tier/user budget permits it; immediate convergence after the first wave is valid.
- Stop when zero unchecked material leads remain, the tier/user budget is exhausted, or 2 consecutive waves produce no new actionable leads.
- At the depth cap, pause and report open leads instead of silently continuing forever.
- Never spawn an expansion worker without decrementing the remaining worker budget in `expansion-log.md`.

Material means: if the lead could change the recommendation, risk assessment, source ranking, or final answer, investigate it.

## Phase 3 - Verification

### Code-shaped claims

For claims about behavior, performance, API compatibility, installation, or “this works”, verify by execution when possible.

Verification worker prompt:

```text
TASK: Verify by execution: <claim>.
SOURCE: <where claim came from>.
CONTRADICTION: <opposing source if any>.
Write and run the smallest self-contained check. Capture command, code, versions, stdout, stderr, and verdict: CONFIRMED / REFUTED / PARTIAL.
End with no new claims beyond the observed output.
```

Journal the output to `verify-<slug>.md`.

### Non-code high-risk claims

The total worker cap covers **every spawned subagent**: first-wave, expansion, verification, retry, and follow-up workers. Decrement the remaining budget before every spawn. When it is exhausted, batch remaining verification in the orchestrator or report the unresolved claims; do not bypass the cap with a new worker type.

Use a claim ledger. A high-risk non-code claim is assertable only if it clears all gates:

- at least 2 independent source domains corroborate it
- one explicit counter-search looked for refutation
- a primary source exists when the claim type has primary sources: filing, standard, official doc, dataset, first-party page

`claim-ledger.md` schema:

```markdown
| claim | risk | domains | primary source | counter-search | status | notes |
|---|---|---|---|---|---|---|
| ... | high | domain1, domain2 | yes/no | query + result | verified/unresolved/refuted | ... |
```

Do not assert unresolved/refuted high-risk claims in the final answer. Put them in gaps or risks.

## Phase 4 - Synthesis

Before finalizing, re-read the journal. Then write `SYNTHESIS.md` with:

```markdown
# Ultraresearch Synthesis: <topic>

## Executive answer
<direct answer or recommendation>

## Confidence
<high/medium/low> - <why>

## Findings by theme
- <claim> [Source/Artifact]

## Evidence table
| claim | evidence | verification | confidence |
|---|---|---|---|

## Contradictions and resolution
- <source A vs source B> -> <resolution>

## Open gaps / unresolved leads
- <gap> - <why not resolved>

## Expansion trace
- Wave 1: ...
- Wave 2: ...

## Next actions
- <practical next step>
```

User-facing response should be a concise report in the conversation language unless the user asked for a long report:

```text
현재 상태: <one-line conclusion>
완료: <what was researched>
핵심 판단: <recommendation>
근거: <3-5 cited bullets>
리스크/빈틈: <unresolved items>
다음 액션: <concrete action>
검증: <how verified>
```

If the budget stopped further expansion, say so plainly and list the highest-impact unresolved leads.

Every material factual claim in the final answer must cite a source, file path, or verification artifact. If a claim is based on reasoning from sources, make the inference explicit.

## Phase 5 - Durable Note Handoff (optional)

If you keep a personal note/wiki system and the result is reusable insight — a product opportunity, investment thesis, or workflow learning:

1. Prepare a note-ready summary.
2. Ask approval before writing any durable note.
3. Include source paths and the ultraresearch session directory.

Do not save temporary task state as durable notes. Skip this phase entirely if no note system is in use.

## Common Pitfalls

1. **Running a normal search and calling it ultraresearch.** Correction: use axes, workers, EXPAND, convergence, and verification.

2. **Using last30days as final proof.** Correction: treat it as attention and lead generation; ground claims elsewhere.

3. **Vague worker ownership.** Correction: assign by source territory, subsystem, or perspective.

4. **Sequential first-wave exploration.** Correction: parallelize up to your environment's limits; if more axes exist, run explicit waves.

5. **Dropping EXPAND leads.** Correction: copy all leads to `expansion-log.md`, including duplicates/dead ends.

6. **Stopping at first good answer.** Correction: apply convergence rules.

7. **Letting workers write shared files.** Correction: workers return text; orchestrator journals.

8. **Asserting high-risk claims without a gate.** Correction: claim ledger or abstain.

9. **No verification for executable claims.** Correction: run code or mark as unverified.

10. **Too much final prose.** Correction: final answer should be decision-oriented and concise unless a full report was requested.

## Verification Checklist

Before final response:

- [ ] User explicitly requested ultraresearch/deep research or task is high-stakes enough and user accepted that mode
- [ ] Core question and axes are documented
- [ ] Risk tier and explicit/default budget are documented
- [ ] First-wave workers had unique axes
- [ ] Total workers, waves, and depth stayed within budget
- [ ] Worker prompts included `## EXPAND` tail requirement
- [ ] Expansion leads were deduped and investigated or closed
- [ ] Convergence rule satisfied or open leads reported
- [ ] Contested/code-shaped claims were verified by execution where possible
- [ ] High-risk non-code claims passed claim-ledger gate or were marked unresolved/refuted
- [ ] Final answer cites sources/artifacts for material claims
- [ ] Session artifacts exist for non-trivial investigations
- [ ] If worth a durable note and a note system exists, ask before saving

## Minimal One-Turn Template

For small but explicit ultraresearch requests:

1. Create 3 axes.
2. Spawn 3 workers in parallel.
3. Extract EXPAND leads.
4. Run one expansion wave for material leads within the low/medium budget.
5. Verify only contested claims.
6. Final concise cited answer.

For full due diligence:

1. Create session journal.
2. Run last30days if the plugin is installed and relevant.
3. Declare high or critical risk and the worker/wave/depth budget.
4. Spawn 4-6 axes across waves within the cap.
5. Run expansion waves only while material leads remain and the explicit budget permits.
6. Claim ledger + executable verification.
7. Write `SYNTHESIS.md` and optionally a durable note draft.
