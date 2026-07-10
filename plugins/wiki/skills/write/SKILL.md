---
name: write
description: Rewrite drafts in the user's own voice for Slack, blog posts, or any human-facing channel. Strips AI-tells (emojis, dividers, meta prefixes, uniform endings) and applies the user's tacit style rules from a personal style file. Use whenever the user asks to polish/refine a draft for posting — "글 다듬어줘", "이거 Slack에 올릴 건데", "/write".
---

# Write

Transform a draft into the user's own writing voice. Designed to suppress RLHF-default "AI tone" (emojis, dividers, completionist structure) and apply the user's tacit style rules.

## Usage

```
/write
```

Or invoke when the user says:
- "글 다듬어줘", "이거 Slack에 올릴 건데"
- "이거 정리해줘" (with a draft attached)
- Provides a raw draft + asks for a final version

## When NOT to Use

- Code comments, commit messages, PR descriptions (different conventions)
- Formal RFC documents
- Technical documentation (formal tone is correct there)

## Process

### Step 1: Load the user's style

If the user keeps a personal style file, load it — e.g. `$QMD_WIKI_ROOT/style/writing-style.md`, or whatever path the user points to. (With the `qmd` CLI installed you can locate it via `qmd search "writing style"`; otherwise `rg` under the wiki root.)

If no style file exists, fall back to the Anti-patterns section below only, and warn the user that the style guide is not yet populated.

### Step 2: Read the input

Identify what the user provided:
- Raw draft (already written, needs polish)
- Bullet-point list (needs to be turned into prose)
- Mixed (some drafted, some bullet)

### Step 3: Transform

Apply the loaded style rules. While transforming, run the Anti-patterns check (below) on every sentence.

### Step 4: Output

- Plain text, no code block wrapper (user will paste directly into Slack)
- No "Here's the polished version:" preamble
- If there are factual claims that look suspicious, append a short "확인 필요:" section at the bottom — do NOT silently rewrite facts

## Anti-patterns (HARD RULES — never violate)

These are RLHF-default tells. They MUST be stripped even if not in the style guide:

1. **No emojis.** Not in titles, not as bullet markers, not anywhere. (🧠 ✅ 💬 → all forbidden)
2. **No horizontal dividers** (`---`) inserted for visual rhythm. Only use if the user used them.
3. **No meta prefixes:**
   - "정리하면", "결론적으로", "핵심은"
   - "→ 실무 적용:", "→ 핵심:", structured arrows
   - "Here's...", "다음과 같습니다"
4. **No completionist closing patterns:**
   - "💬 더 파고들 사람", "More info", "참고 자료"
   - Forced summary line at the end
5. **No uniform sentence endings.** If 5 sentences in a row end with "~입니다", that's an AI tell. Vary endings.
6. **No forced parallel structure.** Each item doesn't need a one-line summary then a body. Let items have different shapes.
7. **No headings for short Slack posts.** `##`, `###` only if the original draft had them.
8. **No "**bold**" emphasis** unless the user uses it. AI overuses bold.

## Pro-patterns (apply when a style file is loaded)

Pulled from the user's style file. Illustrative examples of what such a file might contain:

- Casual endings: "~더라구요", "~네", "~려고해"
- English technical terms kept as-is (chunking, RAG, evidence — not translated)
- Self-disclosure natural ("고민이네", "고민해보게 됐습니다")
- No intro/preamble — start with the main point
- Short sentences mixed with one longer sentence (rhythm)

## Self-check before returning

Before outputting, scan your draft for:

- [ ] Any emoji? → remove
- [ ] Any `---` not in original? → remove
- [ ] Any sentence starts with meta prefix? → rewrite
- [ ] 3+ consecutive sentences with same ending? → vary
- [ ] Closing summary line? → remove unless user wrote one
- [ ] Did I add a heading the user didn't have? → remove

If any check fails, fix before returning.

## Output Format

```
<transformed text>

확인 필요: (only if factual claims look suspicious)
- <claim> — <why suspicious>
```

No "Here's the result:" prefix. No closing remarks. Just the text.

## Feedback Loop

When the user corrects your output:
1. Note what specifically changed (word choice, ending, structure)
2. Suggest adding it to the user's style file (e.g. `$QMD_WIKI_ROOT/style/writing-style.md`) if it's a repeatable pattern
3. Do NOT update the style guide silently — propose first
