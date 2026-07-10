---
name: korean-quality-gate
description: Quality gate that validates human-facing Korean output (docs, issues, PR bodies, chat messages, wiki pages, commit bodies) right before it ships. Mechanically catches AI translationese — leftover English abbreviations, noun-stacking sentences, "A = B" definition style, awkward literal translations, adjacent word duplication — with a shared banlist script, then forces an LLM sentence-level self-review. korean-natural fixes; this gate judges. Triggers — right before exporting any Korean artifact, "/korean-quality-gate", "한국어 검증", "퀄리티 체크", or whenever Korean output quality is in question. Always run as the final step of any task that produces human-readable Korean.
---

# korean-quality-gate

한국어 output을 내보내기 전에 통과시키는 2단 게이트. **스크립트 PASS는 자연스러움을 보장하지 않는다 — "알려진 지뢰가 없다"는 뜻일 뿐이다.**

## 왜 LLM(나)이 근본 원인인가 — 먼저 인정하고 시작한다

어색한 한국어가 계속 나오는 건 게이트가 약해서가 아니라 **내가 영어로 사고하고 한국어로 옮기기 때문**이다. 기본 출력이 번역체라, 의식적으로 누르지 않으면 매번 *새로운* 방식으로 샌다:
- 명사화: "부딪히는 **자리**예요", "진짜 갈리는 **건**" (영어 *the spot where* / *the thing that* 잔재)
- 한 문장에 정보 과적재 — 영어 한 문장을 통째로 옮겨 읽다가 끊김
- 문어체 혼입: "다툴 게 없다", "~로 봅니다"
- 어미 들쭉날쭉: 한 글에 "~어요"와 "~습니다" 혼용

블랙리스트 스크립트로는 이걸 못 막는다. 내가 *이미 아는* 패턴만 잡기 때문이다. **진짜 판정은 LLM이 문장 단위로 직접 한다.** 스크립트는 1차 필터일 뿐, PASS가 떠도 자가검토를 건너뛰면 안 된다.

## 언제 쓰나 (MANDATORY)

사람이 읽을 한국어를 출력하는 **모든** 작업의 마지막 단계. 문서·이슈·PR 본문·Slack 메시지·위키 페이지·회의록·커밋 본문 등. 짧은 대화 답변은 제외하되, **산출물(artifact)로 남는 한국어는 예외 없이 게이트를 태운다.**

`korean-natural`로 다듬은 직후에도 마지막에 이 게이트로 PASS를 확인한다. 다듬기와 판정은 별개다.

## 워크플로우 (2단)

1. 한국어 산출물을 만들거나 고친다 (필요시 `korean-natural` 먼저).
2. **1단 — 스크립트(빠른 지뢰 필터):**
   ```bash
   python3 "${CLAUDE_PLUGIN_ROOT}/scripts/check_korean.py" <파일>
   printf '%s' "$DRAFT" | python3 "${CLAUDE_PLUGIN_ROOT}/scripts/check_korean.py" -   # stdin
   ```
   URL·위키 페이지처럼 파일이 아닌 곳의 텍스트는 그대로 가져와 stdin으로 흘려 넣어 검사한다. (Confluence Cloud를 쓴다면 `--confluence <pageId>` 옵션으로 페이지 본문을 직접 가져올 수도 있다 — env: `JIRA_BASE_URL`/`JIRA_EMAIL`/`JIRA_API_TOKEN`.)

   FAIL이면 고치고 PASS 날 때까지. 종료코드 0=PASS, 1=FAIL.
3. **2단 — LLM 자가검토 (이게 진짜 판정, 스킵 금지):** 스크립트 PASS여도 **문장을 하나씩** 아래 질문으로 다시 본다.
   - 이 문장, **처음부터 한국어로 쓴 게 맞나?** 영어 문장을 옮긴 티가 나면 다시 쓴다.
   - **명사화**가 있나? "~하는 자리/건/것" → 동사로 풀기 ("부딪히는 자리예요" → "부딪혀요")
   - **한 문장에 정보가 너무 많나?** 끊어 읽다 멈칫하면 두세 문장으로 쪼갠다.
   - **문어체가 섞였나?** "다툴 게 없다" → "반박할 게 없어요"
   - **어미가 일관되나?** 한 글 안에서 "~어요"/"~습니다" 섞이면 하나로.
   - 소리 내 읽었을 때 동료가 메신저에 칠 법한 문장인가?
4. 1·2단 모두 통과한 뒤에만 "완료" 또는 사용자에게 출력. **스크립트 PASS만으로 완료라 하지 않는다.**

## 검사하는 룰 (스크립트와 1:1)

| 룰 | 잡는 것 | 예시 |
|----|---------|------|
| R1 인접중복 | 같은 단어 연속 | "사내 사내", "따로 따로" |
| R3 약어잔존 | 번역 가능한 영어 약어 | default·wrapper·side-effect·dead branch·트리거·exhaustive 체크·JSX다움 |
| R4/5 번역투 | 영어식 술어·군더더기 | ~를 필요로/가능하게 한다, 자동 발생, ~를 수행한다, ~에 위치한다, 정합성이 깨진다 |
| R4b 명사쌓기 | 추상명사 덩어리 + 영어식 술어 | "상황별 우선순위 문제로 봅니다" → "상황에 따라 뭘 먼저 챙길지 따져봐야" |
| R7 어색표현 | 직역은 아니나 부자연 | "공존이에요", "~의 위상", 정의식 "A = B" |

문서 단위 추가 검사(스크립트 외, 수동):
- **R2 문단/h2 통째 중복** — 같은 문단/헤딩이 2번
- **R6 decision-list 본체↔fallback 일치** — Confluence decision-list는 `<ac:adf-content>`와 `<ac:adf-fallback><li>`에 텍스트가 2벌 복제된다. 한쪽만 고치면 다른 쪽에 영어가 남는다. `str.replace(old,new)`로 **양쪽 동시 치환**.

## 보존할 것 (위반 아님)

- 기술 표준어: `useQuery`/`useSuspenseQuery`/`Suspense`/`ts-pattern`/`loading.tsx`/`FSD`/`overlay-kit`/`styled`/`className` 등
- 고유명사: 레포명(my-service-web 등), 함수·심볼명(clearSession), 폴더명(features)
- 코드블록·인라인 코드·URL (스크립트가 자동 제외)
- 도메인 ID: `P-005`, `L0`, `F4` 등 그 프로젝트의 문서 ID 체계

## 새 어색함을 발견하면

룰에 없던 패턴을 사람이 잡으면(사용자 지적 포함), **즉시 `check_korean.py`의 해당 BAN 리스트에 추가**한다. 이게 이 게이트의 핵심 — 한 번 놓친 건 두 번 놓치지 않게 누적한다. (Setup cost YES, per-task cost NO.)

## str.replace 매칭 실패 주범 (Confluence 수정 시)

storage HTML은 `&quot;`·`&mdash;`·`&middot;`·`&lt;&gt;`로 인코딩되고 `<code>`/`<strong>` 태그가 문장 중간에 삽입된다. 치환이 MISS 나면 raw를 떠서 정확한 문자열을 확인할 것. PUT 직후 즉시 re-GET으로 검증(에디터 자동저장 충돌로 본문이 오염된 사례 있음).

## 관련

- `korean-natural` (이 플러그인 동봉) — 직역체를 고치는 skill (이 게이트는 그 결과를 판정)
- `awesome-korean` (이 플러그인 동봉) — 교정+판정을 한 흐름으로 묶은 통합 skill
- evaluator 스크립트: `${CLAUDE_PLUGIN_ROOT}/scripts/check_korean.py`
