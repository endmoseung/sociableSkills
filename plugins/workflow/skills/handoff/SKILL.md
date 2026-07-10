---
name: handoff
description: Summarize the current session's work and save a resume file (~/.claude/resume.md) so the next session can pick up exactly where this one left off. Use when the user says "/handoff", "핸드오프", "세션 정리해줘", "다음 세션 준비해줘", or when a long session should continue in a fresh one.
---

# handoff

Summarize the current session and save a resume file so the next session can pick up exactly where this one left off.

---

## When to Use

- User says "/handoff", "핸드오프", "세션 정리해줘", "다음 세션 준비해줘"
- Session is getting long and user wants to continue in a fresh session

---

## Behavior

### Step 1: Gather current state

Run the following to understand what's been done:

```bash
git -C "$(pwd)" status 2>/dev/null
git -C "$(pwd)" diff --stat HEAD 2>/dev/null
git -C "$(pwd)" log --oneline -5 2>/dev/null
```

Also check:
- Current working directory
- Any active tasks or in-progress files from the conversation

### Step 2: Write ~/.claude/resume.md

Overwrite `~/.claude/resume.md` with the following structure:

```
이전 세션에서 이어지는 작업입니다. 아래 컨텍스트를 읽고 "이해했어, 이어서 시작할게" 라고만 말해주세요. 작업을 바로 시작하지 말고 제가 먼저 지시할게요.

---

## 작업 중인 프로젝트
[project name and path]

## 작업 요약
[2-3 sentences: what was being worked on and why]

## 완료된 작업
- [done item 1]
- [done item 2]

## 남은 작업
- [ ] [todo item 1]
- [ ] [todo item 2]

## 중요한 결정사항
- [key decision or constraint to remember]

## 현재 파일 상태
[git status / diff summary if relevant]

## 다음 시작 포인트
[exact next step — be specific enough that no re-investigation is needed]
```

### Step 3: Confirm to user

Tell the user:
- `~/.claude/resume.md` 저장 완료
- 다음 세션을 시작할 때 이 파일을 읽고 재개하라고 지시하면 이어서 진행된다. 예:
  - 새 세션에서 "`~/.claude/resume.md` 읽고 이어서 진행해줘"라고 말하거나,
  - 셸에서 바로 이어 시작하려면: `claude "$(cat ~/.claude/resume.md)"`
