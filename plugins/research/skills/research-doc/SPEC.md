# research-doc — Design Spec

**Skill type:** Technique / pipeline (not discipline-enforcing)

## One-line identity

`/research-doc <URL or natural-language request>` analyzes a GitHub repo OR a general
doc/webpage through 4 lenses (architecture · technique · product · adoptability), then
produces **a markdown master report + a document-style HTML view auto-opened in the browser**.

## Input

Free-form argument after the skill name — a URL, a natural-language request, or both.
The skill reads the argument, extracts any URL, and decides the track itself.
No fixed `argument-hint` — fully flexible per user decision.

- `https://github.com/...` → **GitHub track**
- any other URL → **Web track**
- no URL → AskUserQuestion for the target

## Pipeline (5 steps)

| Step | Action |
|------|--------|
| 1. Parse & branch | Extract URL from the free-form arg; regex `github.com` → GitHub track, else Web track. No URL → ask. |
| 2. Collect | **GitHub:** `git clone --depth 1` to a temp dir → Explore subagent extracts structure / key files / code patterns. **Web:** WebFetch the body, WebSearch for context if thin. |
| 3. 4-lens analysis | ① architecture·structure ② technique·implementation ③ product·concept·positioning ④ adoptability·ops. Weight auto-adjusts by target type (docs → ①② lighter). |
| 4. Markdown master | Write a structured `.md` report. Optionally save it into the user's personal note/wiki system, if one exists. |
| 5. HTML view + serve | Render the same content into a self-contained HTML (document style) → save to the output folder (default example: `~/Documents/htmls/`, user-configurable) → start a local HTTP server → open the localhost URL in the default browser. |

## Markdown master structure

```
# {name} 분석   (meta: URL · type · date · one-line summary)
## 1. 한눈에 (TL;DR)
## 2. 아키텍처·구조        ← lens ①
## 3. 기술·구현 기법        ← lens ②  (call out borrowable patterns)
## 4. 제품·컨셉·포지셔닝     ← lens ③
## 5. 채용·운용 가능성       ← lens ④
## 6. 핵심 인용·링크
## 7. 한 줄 결론
```

## File layout

```
skills/research-doc/
├── SKILL.md              # pipeline definition (main)
├── SPEC.md               # this file
└── templates/
    └── report.html       # document-style HTML template
```

## Policy constraints

- HTML output folder defaults to `~/Documents/htmls/` as an example; the user can point it anywhere. Avoid hidden/tool folders — some environments restrict opening HTML from them.
- Open via a local HTTP server, since some environments block `file://` HTML.
- Saving the markdown master to a personal note system is optional — only if the user runs one.
- The report is human-facing prose, so it should read naturally in whichever language it is written.

## Non-goals

- Not a code-execution / build tool — it reads and analyzes, does not run the target.
- Not a dashboard with heavy charts — analysis reports read better as document HTML.
- Does not invent content not present in the source.
