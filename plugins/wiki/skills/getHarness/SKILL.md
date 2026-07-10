---
name: getharness
description: Use when starting any agentic / harness-engineering task (skill·hook·subagent orchestration·agent eval·memory·workflow scaffold design) and the relevant know-how isn't loaded yet — runs a qmd query over the wiki's agentic knowledge pool, reads the top hits, and follows their `relates:` graph to mount the context. A query-based search on-ramp, NOT a fixed bulk load. Trigger — "/getHarness <주제>", "harness 지식 가져와", "agentic 작업 시작", "에이전트 하네스 맥락 로드".
---

# getHarness — agentic / harness-engineering 지식 온램프

## 무엇인가

agentic·harness engineering 작업(스킬 설계, 훅, 서브에이전트 오케스트레이션, 에이전트 eval, 메모리, 워크플로우 스캐폴드)을 시작하기 직전, 개인 위키에 쌓인 관련 지식을 **쿼리로 찾아 컨텍스트에 장착**하는 부트스트랩 스킬.

전제: 위키(`$QMD_WIKI_ROOT` — 없으면 사용자에게 위키 루트를 물어본다)에 해당 도메인 문서가 쌓여 있어야 한다. 문서가 수십~수백 개로 흩어져 있고 README/인덱스가 없는 상황이 이 스킬의 홈그라운드다 — 통째 로드는 불가능하고 토큰 낭비다. 그래서 이 스킬은 **검색 진입점**이다: 주제를 받아 `qmd query`로 상위 문서를 찾고, 그 문서의 `relates:` 그래프를 따라 1-hop 뻗어서, 딱 필요한 만큼만 정독해 장착한다.

**핵심 원칙:** 산출물은 사용자에게 보여주는 요약이 아니라, 내 작업 컨텍스트에 올라온 맥락 그 자체다. 다 읽으면 "장착 완료 + 무슨 작업 할까요"만 짧게 말하고 멈춘다.

## 언제 쓰나

- 스킬/훅/오케스트레이션/에이전트 eval/메모리/워크플로우 하네스를 새로 만들거나 고치는데, 이미 정리해 둔 패턴·결정·실패사례가 컨텍스트에 없는 새 세션일 때
- "이거 하네스 엔지니어링 관점에서 어떻게 하지", "예전에 비슷한 거 정리한 거 있었는데" 같은 운을 뗐는데 그 지식이 안 올라와 있을 때

**안 쓰는 경우:**
- 이미 같은 세션에서 같은 주제로 getHarness를 돌렸을 때 (중복 로드 금지).
- 단발 사실 질문 하나면 — `getwiki`로 한 번 조회하면 된다. 이 스킬(relates 그래프 확장·evidence 층화)까지 안 띄워도 됨.
- 코드 레포의 *현재 상태*가 필요한 거면 레포를 직접 읽어라 (여기는 하네스 *지식*).

## 어디를 검색하나 (권장 예시 — 위키 실제 구조에 맞춰 조정)

| 출처 | 경로 (예시) | 성격 |
|------|------|------|
| **본진** | `shared/ai-native/` | agentic/harness 지식의 대부분. orchestration·verification·hooks·memory·skill-design·eval·doom-loop 등. **검색으로만 진입.** |
| **레퍼런스 카탈로그** | 위키에 오픈소스 하네스 레퍼런스를 정리한 카탈로그 폴더가 따로 있다면 | 특정 레포의 하네스 작업이면 여기부터. |
| **횡단 원칙** | `shared/principles/` | 엔지니어링 원칙. 임의 결정 다툼 전 확인. |

> `qmd` CLI 전제: `npm install -g @tobilu/qmd` (github.com/tobi/qmd).
> `qmd`가 없으면 `rg` 폴백 — `rg -il "<주제 키워드>" "$QMD_WIKI_ROOT"`로 후보 파일을 찾아 정독한다.

## 절차

### A. 주제가 주어졌을 때 — `/getHarness <주제>`

1. **검색.** 주제를 그대로 semantic 쿼리로 던진다.
   ```bash
   qmd query "<주제>" --limit 8
   ```
   - 결과는 `qmd://<path>:line` + Title + Score + 발췌로 나온다.
   - ⚠️ **느리다 (확장+rerank로 ~20초).** 한 번에 충분히 넓게 묻고, 같은 주제를 잘게 쪼개 반복 query하지 마라. 더 좁히고 싶으면 결과 path를 `grep`으로 거른다 (query에 path 필터 플래그는 없다).
   - 키워드가 명확하면(파일명·고유어) `qmd search "<키워드>"`(BM25, LLM 없음 → 즉시)가 더 빠르다.

2. **정독.** 상위 결과 중 Score 높고 주제에 맞는 **2~4개**를 통째로 읽는다.
   ```bash
   qmd get shared/ai-native/<파일>.md
   # 또는 여러 개: qmd multi-get "shared/ai-native/{a,b,c}.md"
   ```
   **근거 등급(evidence)을 보고 읽어라.** 각 문서 frontmatter의 `evidence:`(`paper`·`benchmark`·`practitioner`·`mixed`·`none`)가 수치의 신뢰도다. qmd score(적합도)는 못 만지니, *어떤 걸 먼저 읽고 어떻게 전할지*를 evidence로 가른다:
   - **정량 수치가 결정에 걸리는 질문**(임계값·비용·"얼마나") → `paper`/`benchmark`부터. `practitioner` 숫자는 잠정값으로 표시. paper급이 없으면 "측정값 없음"이라고 밝혀라(블로그 추정을 측정값처럼 내지 마라).
   - **패턴·방법론(질적) 질문** → evidence 무관, 개념 적합도로. `none`을 거르지 마라 — 패턴은 거기 산다.
   - **섞이거나 안 밝힌 질문(대부분)** → 등급 가리지 말고 끌어오되, **답을 층화**한다: "측정값(paper/benchmark): … / 실무 추정(practitioner): …". 블로그의 2~3K 추정과 arXiv 측정치를 같은 무게로 섞지 마라.
   - 보고하는 모든 숫자엔 등급을 붙여라 — 예 "(paper)", "(practitioner — 추정)". 등급 없는 숫자는 검증 안 한 숫자다.

3. **그래프 1-hop 확장.** 읽은 문서에 frontmatter `relates:`가 있으면 그걸 보고, 지금 작업에 직접 걸리는 것만 1-hop 더 가져온다. 욕심내지 마라 — relates를 끝까지 따라가면 한참을 읽게 된다. **작업에 닿는 것만.** relates가 없는 문서면 2번의 query 결과 안에서 다음 후보를 고른다.

4. **장착.** 읽은 핵심(패턴·결정·실패사례·금기)을 머릿속에 정리한다(출력 X).

### B. 주제가 없을 때 — `/getHarness`만

오리엔테이션 모드. 무엇이 쌓여 있는지 축을 잡는다.
1. 위키에 레퍼런스 카탈로그/인덱스 문서가 있다면 그것부터 `qmd get`으로 읽는다 (전체 그림).
2. 대표 축을 훑는 쿼리 한두 개 — 예: `qmd query "subagent orchestration verification hook skill design memory" --limit 10`. 결과 title만 봐도 어떤 주제 클러스터가 있는지 감이 온다.
3. 사용자에게 "어느 쪽(오케스트레이션 / 검증·eval / 훅 / 메모리 / 스킬설계 …) 파볼까요?" 물어 B를 A로 좁힌다.

## 로드 후 행동

1. 읽은 문서를 머릿속에서 한 줄씩 정리한다 (출력 X, 내부 정리).
2. 사용자에게 **짧게만** 알린다: 무슨 주제로 뭘 장착했는지 1~2줄 + "이어서 무슨 작업 할까요?" — 이 한 줄이 "이미 로드됨" 표식. 위쪽 대화에 이미 있으면 재실행 금지.
3. 긴 요약·브리핑 쏟지 마라. 사용자가 1차 독자가 되면 안 된다. 맥락은 **다음 작업을 위한 연료**지 산출물이 아니다.
4. 사용자가 작업을 지시하면 — 그 작업에 맞는 스킬(스킬 작성 가이드, 훅 설정 도구, 오케스트레이션 워크플로우 등)을 먼저 띄우고, 팀/개인의 플래닝 워크플로우가 있다면 그걸 탄다.

## 작업이 끝난 뒤 (auto-capture)

하네스 작업에서 재사용 가능한 결과(새 패턴·결정·디버깅 결론)가 나오면 **위키에 마크다운으로 남기고 색인한다** — 다음 getHarness가 그걸 검색으로 다시 찾도록. 저장·배치·인덱싱은 `setwiki` 스킬에 맡긴다(직접 `qmd update`·`qmd embed`를 치지 않는다).

## 흔한 실수

| 실수 | 대신 |
|------|------|
| 도메인 문서 수백 개를 통째로 읽으려 함 | 절대 안 됨. `qmd query`로 찾아 상위 2~4개 + relates 1-hop만 |
| 같은 주제를 잘게 쪼개 query를 5번 반복 (매번 ~20초) | 한 번 넓게 묻고, 좁히기는 결과 `grep` / `relates` 그래프로 |
| `relates:`를 끝까지 따라가다 절반을 읽음 | 1-hop, 작업에 직접 닿는 것만 |
| 읽고 나서 긴 브리핑 출력 | 장착 완료 1~2줄 + 다음 작업 질문만 |
| 경로를 추측해서 `qmd get` (죽은 링크) | query 결과에 찍힌 실제 path만 get. 못 찾으면 그 문서만 빼고 보고 |
| 하네스 *지식*인데 코드 레포 *상태*를 읽으려 함 | 코드 레포 상태는 레포에서 직접. 여기는 지식만 |
| 한 문서도 못 읽었는데 "다 로드함"이라 함 | 실제 읽은 것만 보고 |
| 같은 세션에서 같은 주제로 또 getHarness | 이미 로드됐으면 재실행 금지 |
