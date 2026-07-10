---
name: llm-watch
description: Track frontier (Claude/GPT/Gemini/Grok) and open-source (DeepSeek/Llama/Qwen) LLM releases, pricing, benchmarks, and prompt-impacting behavior changes — then diff against a wiki baseline doc and update only what changed. Trigger — "/llm-watch", "LLM 동향", "최신 모델 알아와", "프론티어 모델 업데이트", "새 모델 나왔나", "요즘 LLM 뭐 나왔어".
---

# llm-watch

## Overview

이미 위키에 쌓인 LLM 동향 지식을 **baseline**으로 삼아, 지난 30일 새 정보와 **diff**를 떠서 *바뀐 것만* 골라 문서를 갱신한다. 핵심 원칙: **전체를 다시 수집하지 않는다. 바뀐 것만 잡는다** (collect everything = collect nothing).

새 수집 엔진을 만들지 않는다 — 수집(아래 optional prerequisite 참고) + 위키(저장소) + 품질 게이트(출력)를 **조립**할 뿐. 이 스킬의 본체는 step 3의 **diff 로직**이다.

위키 루트는 `$QMD_WIKI_ROOT` — 환경변수가 없으면 사용자에게 위키 루트를 물어본다.

**Optional prerequisites:**
- `last30days` 스킬(별도 설치) — 최근 30일 소셜/웹 신호 수집 엔진. 없으면 step 2를 WebSearch로 대신한다.
- `korean-quality` 플러그인 — 설치돼 있으면 step 6에서 한국어 출력 품질 게이트로 쓴다.

## When to use

- 사용자가 "요즘 LLM 뭐 나왔어", "최신 모델 알아와", "프론티어 업데이트" 류를 물을 때
- 새 모델 출시 소식을 듣고 내 지식을 갱신하고 싶을 때
- (자동화 후) cron이 주기적으로 호출할 때

**쓰지 않을 때:** 특정 한 모델의 상세 스펙만 궁금할 때(그냥 WebSearch), 코드/API 사용법(해당 API 문서/스킬).

## Tracked scope (이 7개만 — 나머지는 버린다)

| 분류 | 모델 |
|------|------|
| Frontier | Claude (Anthropic), GPT (OpenAI), Gemini (Google), Grok (xAI) |
| Open-source | DeepSeek, Llama (Meta), Qwen (Alibaba) |

"모든 LLM 뉴스"를 담지 않는다. 위 7개 계열 + 프롬프트 작성에 영향 주는 변화만.

## Workflow

### 1. baseline 로드 — 지금 아는 상태부터 (diff의 기준)
```bash
# 파일명 날짜는 매달 바뀐다. 하드코딩하지 말고 항상 query로 최신본을 찾아라.
qmd query "frontier LLM landscape"
# 또는 파일명 날짜 최댓값을 직접 고른다 (경로는 권장 예시 — 위키 구조에 맞춰 조정):
ls "$QMD_WIKI_ROOT/shared/ai-native/" | grep frontier-llm-landscape | sort | tail -1
```
찾은 최신 `frontier-llm-landscape-*.md`를 `qmd get`으로 읽는다. `qmd`가 없으면 `rg -l "frontier-llm-landscape" "$QMD_WIKI_ROOT"` 폴백으로 찾는다. **이 baseline 없이 step 2로 가지 마라** — 그러면 그냥 전체 재수집이 되어 이 스킬의 존재 이유가 사라진다. (baseline 문서가 아직 없으면 이번 실행이 첫 baseline을 만든다고 사용자에게 알리고 진행.)

### 2. 수집 — 기존 엔진 재사용
`last30days` 스킬이 설치돼 있으면 호출한다. 쿼리에 추적 대상 7개를 명시:
```
last30days('frontier and open-source LLM model releases: Claude GPT Gemini Grok DeepSeek Llama Qwen — new versions, pricing, benchmarks')
```
없으면 같은 범위를 WebSearch로 직접 수집한다.
**오픈소스 커버리지 주의:** 수집이 DeepSeek/Llama/Qwen을 약하게 잡으면, HuggingFace trending·GitHub releases를 WebSearch로 보강한다.

### 3. DIFF — 스킬의 본체
baseline 문서와 수집 결과를 비교해 **오직 바뀐 것만** 추출한다. 4종류로 분류:

| diff 종류 | 무엇을 보나 |
|-----------|-------------|
| 새 모델 | baseline 표에 없던 모델명/버전 등장 |
| 가격·스펙 변동 | 표의 숫자(가격·context·output) 변화 |
| 벤치마크 변동 | 순위 역전, 새 SOTA |
| **프롬프트 영향** | 동작 방식 변화(adaptive thinking, tool triggering 등) → 마이그레이션 필요 |

안 바뀐 항목은 **버린다**. diff가 0건이면 "변경 없음"으로 끝내고 문서를 건드리지 않는다.

### 4. 신뢰도 게이트 (확증편향 방지)
각 diff 항목에 **라벨 + 출처 URL을 반드시** 붙인다. 라벨 없으면 기재 금지:

- `[확정]` — 공식 문서/모델카드에 명시
- `[벤더발표]` — 벤더 자체 벤치, 독립검증 전
- `[소문]` — 3차 출처·미출시 추정

Goodhart's law 주석: 벤더 벤치는 실사용과 괴리 가능 → "직접 eval 권장" 한 줄 유지.

### 5. 저장·인덱싱 — 덮어쓰기 아니라 갱신
- 위키의 `frontier-llm-landscape-*.md`(예: `shared/ai-native/` 아래)를 **update** (표의 바뀐 행만 고치고 `date`·`status: fresh` 갱신, 기존 내용 보존)
- 프롬프트 영향(step 3의 4번째 종류) 있으면 프롬프트 마이그레이션 노트(예: `shared/ai-native/prompt-migration-on-model-upgrade.md`)에도 워크드 예시로 추가
- 새 모델이 큰 변화면 별도 문서 신설 — 위치 판단은 `setwiki` 스킬
- 파일을 고치거나 신설한 뒤 `setwiki` 스킬에 넘겨 인덱싱(`qmd update && qmd embed`)을 맡긴다. `qmd`를 직접 치지 않는다. (`qmd` 미설치면 인덱싱은 생략된다.)

### 6. 출력 — 사용자 언어로 정제
"이번 변경점 N개"를 흐름 설명체로 풀어 전한다. 각 항목: 무엇이 → 어떻게 바뀜 → 프롬프트 영향 유무 → 라벨·출처.

한국어로 출력한다면, `korean-quality` 플러그인이 설치돼 있는 경우 출력 직전 그 품질 게이트로 PASS를 확인하면 좋다 (FAIL이면 다듬어 재판정).

## Common mistakes

| 실수 | 고침 |
|------|------|
| baseline 안 읽고 바로 수집 | step 1 먼저 — 그래야 diff가 됨. 전체 재수집은 스킬 무력화 |
| frontier만 보고 오픈소스 빠뜨림 | step 2 쿼리에 7개 명시. 약하면 HF/GitHub 보강 |
| 벤더 수치를 라벨 없이 나열 | step 4 — 모든 항목에 [확정/벤더발표/소문] |
| 문서 통째로 덮어씀 | step 5 — 바뀐 행만 update, 기존 보존 |
| 안 바뀐 것도 "정리"한답시고 다시 씀 | diff 0건이면 문서 안 건드림 |

## 비-목표 (하지 않는 것)

- 새 수집 엔진 제작 (있는 수집 수단 재사용)
- 자동 실행 (처음엔 수동. cron 자동화는 품질 검증 후 별도로 래핑)
- 7개 외 모델·일반 AI 뉴스 수집

## 자동화 경로 (나중)

이 스킬을 손으로 며칠 돌려 diff/필터 품질이 확인되면, 같은 스킬을 cron으로 래핑한다. 받침대(수동) 먼저, 자동화는 검증 후.
