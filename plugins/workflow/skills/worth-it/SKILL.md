---
name: worth-it
description: Mechanically audits whether an idea, decision, or direction is worth doing at all — before any code exists. Not "is the code correct" (verify) and not "is the output readable" — it fills the gap of "should we even do this". Runs 5 fixed steps (premise audit → disconfirming evidence first → compare against what already exists → measurability check → smallest testable slice) and ends with exactly one verdict - GO (narrow) / NO-GO / need-more-data. Trigger — "/worth-it", "이거 할 가치 있나", "이거 의미 있나", "도입할 만한가", "만들 가치 있나", or right before adopting a new tool, system, abstraction, or process. Explicit invocation only (never auto-fires).
---

# worth-it — "이거 할 가치 있나" 검증

새 도구·시스템·추상화·프로세스·아이디어를 들이기 전에 "애초에 이걸 해야 하나"를 따진다. 옹호가 아니라 **회의(skeptic)가 기본 스탠스**. 확증편향을 절차로 막는 실행 도구판.

## When to use

- 새 도구/제품 도입 검토 ("새 노트 도구 도입할까")
- 새 시스템/추상화 설계 검토 ("self-improving 루프 만들까")
- 새 프로세스/규칙 추가 검토 ("이 워크플로우 도입할까")
- "이거 의미 있나 / 할 가치 있나"라는 자기 의심이 들 때

## When NOT to use

- 코드가 도냐 → `verify`
- 출력 한국어 품질 → `korean-quality-gate` (korean-quality 플러그인, 설치돼 있다면)
- PR 코드 정합성 → 코드 리뷰
- 계획 기준 충족 → `realwork`의 Evaluator 단계
- 이미 하기로 결정된 것의 구현 → `realwork`

## The 5 Steps (순서대로, 건너뛰지 않는다)

### 1. 전제 감사 (Premise audit)
이 아이디어가 깔고 있는 "당연하다고 친 전제"를 끄집어낸다. load-bearing(이게 틀리면 전체가 무너지는) 전제를 콕 집는다.
> 예: "self-improving이 필요하다" ← 정말 필요한가? 무엇이 그걸 요구하나?

### 2. 반대 증거 먼저 (Disconfirm first)
옹호하지 말고, **안 될 이유·반대 사례·실패 패턴부터** 찾는다. 첫 문장이 사회적 신호("좋은 생각이에요")면 위반. 근거 있는 반대 주장으로 시작.

### 3. 이미 있는 것과 대조 (Already have it?)
비슷한 걸 이미 갖고 있나? 있으면 **"새로 만들 가치"는 차이분(delta)만큼만**이다. 전체 가치가 아니라 차이의 가치를 잰다.
> 예: 새 노트 도구 ↔ 기존 위키 — 기능이 거의 다 겹치고 "관계 그래프" 하나만 delta. 그 delta 하나가 도입 비용을 정당화하나?

### 4. 검증 가능성 체크 (Can you measure the win?)
이게 "값을 했다"를 **객관적으로 잴 수 있나?** 못 재면 강한 NO-GO 신호다.
> 근거: self-improving은 객관적으로 검증 가능한 영역에서만 작동한다. 못 재는 영역에서 돌리면 "점수만 오르고 실제론 안 나아지는"(reward hacking) 함정.

### 5. 좁은 버전 제안 (Smallest testable slice)
GO라면 "전부 다" 대신 **가장 작은, 검증 가능한 조각**을 제안한다. 그리고 **1순위 추천이 틀릴 조건 1개**(반대 가설)를 반드시 같이 댄다. 일반적 hedge("상황에 따라 다름")는 무효 — 구체적 조건이어야 한다.

## 출력 형식

판정은 **셋 중 하나로 단정**한다. "음 좋을 수도…" 식 회피 금지.

```
## worth-it: <대상>

1. 전제: <load-bearing 전제 1-2개>
2. 반대 증거: <안 될 이유·실패 사례>
3. 이미 있는 것: <겹치는 것 / delta>
4. 검증 가능성: <잴 수 있나 — 있으면 무엇으로, 없으면 그게 위험>
5. 좁은 버전: <가장 작은 조각> · 반대 가설: <1순위가 틀릴 구체적 조건>

판정: GO (좁게) / NO-GO / 데이터 더 필요
근거: <한 문단>
```

- **GO**: 좁은 버전으로 할 가치 있음. 반드시 좁은 버전 + 반대 가설 동반.
- **NO-GO**: 안 하는 게 낫다. 왜 안 되는지 핵심 근거 명시.
- **데이터 더 필요**: 지금은 못 정함. **무엇을 보면 정할 수 있나**를 구체적으로 (그냥 "더 알아봐야"는 무효).

## 결과 저장 (선택)

결정 기록을 남길 노트 시스템(개인 위키·decision log 등)이 있으면, **GO 판정이 난 것만** 결정 기록으로 남긴다. NO-GO·데이터-더-필요는 답변으로만.

- 저장 형식: 대상 / 판정 / 좁은 버전 / 반대 가설 / 날짜. 그래야 나중에 "그때 왜 GO 했나 + 반대 가설이 현실이 됐나"를 추적할 수 있다.
- 노트 시스템이 없으면 이 단계는 건너뛴다.

## Anti-patterns

- ❌ 5단계 중 2번(반대 증거)을 건너뛰고 바로 옹호 → 확증편향
- ❌ 3번(이미 있는 것) 누락 → 이미 가진 걸 또 만드는 헛수고
- ❌ 판정을 "좋을 수도 있고 아닐 수도"로 회피 → 셋 중 하나로 단정해야 함
- ❌ GO인데 "전부 다" 권하기 → 가장 작은 검증 가능한 조각으로 좁혀라
- ❌ 반대 가설을 "상황에 따라 다름" 같은 일반 hedge로 → 구체적 조건이어야 함
- ❌ 자동 발동 → 이 스킬은 명시적 호출 전용

## 관련

- `verify` — "만든 게 맞나" 검증. 이 스킬은 "만들 가치 있나" 검증으로, 채우는 빈칸이 다르다.
- `realwork` — 하기로 결정된 것의 실행 워크플로우. worth-it이 GO를 내면 realwork로 넘어가는 흐름이 자연스럽다.
- 발산·탐색형 리서치 도구가 따로 있다면 발산은 거기서, "그 중 할 가치 있는 게 뭔가"는 여기서.
