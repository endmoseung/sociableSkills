---
name: research-dashboard
description: "Turns a last-30-days topic research into a self-contained visual HTML dashboard — picks visualization modules (cards / ECharts timeline / source chart / pattern split) to match the topic. Optional prerequisite: the last30days plugin (public marketplace) as the data source; falls back to WebSearch without it. Trigger — '/research-dashboard <topic>', '시각화해서 리서치', 'last30days 결과를 대시보드로', '지난 30일 ~ 시각화', 'research dashboard for <topic>'."
user-invocable: true
allowed-tools: Bash, Read, Write, Edit, Skill, AskUserQuestion, WebSearch
argument-hint: "research-dashboard AI 네이티브 제품 PM | research-dashboard nvidia earnings"
---

# research-dashboard

지난 30일 토픽 리서치 결과를 **self-contained HTML 대시보드**로 시각화합니다.

**전제(선택):** 데이터 소스로 `last30days` 플러그인(공개 마켓플레이스)이 설치돼 있으면 그 스킬을 호출해 씁니다. 설치돼 있지 않으면 `WebSearch`로 직접 수집하되, 소스 커버리지(커뮤니티·SNS 신호)가 얕아진다는 점을 사용자에게 알립니다.

## When to invoke

- 사용자가 `/research-dashboard <topic>` 호출
- "리서치 결과 시각화해줘", "last30days를 화면으로 보고싶다", "지난 30일 ~ 대시보드로 정리" 같은 요청

## Pipeline (5 steps)

### Step 1 — Topic 확정
- 인자가 없으면 `AskUserQuestion`으로 토픽을 받음
- 인자가 모호하면 (예: "AI") 1회만 각도 좁히는 질문 (다중선택 X — 빠른 분기)

### Step 2 — 데이터 수집 (last30days 플러그인 우선)
`last30days` 플러그인이 설치돼 있으면 `Skill` 도구로 해당 스킬을 호출하고 인자에 토픽을 전달한다.
출력 텍스트(클러스터, 링크, 인용, 커버리지 노트)를 그대로 받아 다음 단계로.
플러그인이 없으면 `WebSearch`로 최근 30일 자료를 수집해 같은 형태(클러스터·링크·커버리지 노트)로 정리하고, 커버리지 한계를 명시한다.

### Step 3 — 시각화 구성 결정 (토픽 성격 판단)
받은 결과를 보고 아래 중 어떤 시각화 모듈을 켤지 LLM이 결정한다. 토픽마다 다르므로 고정 X.

| 모듈 | 사용 조건 |
|------|----------|
| **Big Numbers Strip** | 핵심 수치(가격/점유율/지표)가 3개 이상일 때 헤더 아래 상단 띠 |
| **Cluster Cards** | 항상 ON. 기본 레이아웃 |
| **ECharts Timeline** | **모든 조건을 만족할 때만** ON: (a) 날짜 이벤트 5개 이상 (b) 이벤트 간 **시간적 인과/모멘텀**이 있음 — 즉 "X가 일어나서 Y가 일어났다" 또는 "Z 시점에 시장이 반응" 같은 시퀀스 의미가 살아있어야 함 (c) 가격/지수 라인이 있거나, 없더라도 이벤트가 시간축 위에서 클러스터링되어 "흐름"을 만들어야 함. <br>❌ **OFF 케이스**: 트렌드/패션/문화 토픽처럼 이벤트가 단발 발표(컬렉션·기사 게시·룩북)만 나열되고 시간 순서가 분석에 기여하지 않을 때. 이벤트가 단순 "최근 보도 리스트"로 환원되면 클러스터 카드 + 인라인 날짜 배지로 충분. <br>활성 시: 가격 라인 있으면 마커 오버레이, 없으면 카테고리 스윔레인. 데이터줌 슬라이더 + 십자 axisPointer + 호버 툴팁 필수. |
| **Source Distribution Chart** | 커버리지 노트에서 소스별 비중 차이가 클 때 (도넛/막대) |
| **Pattern vs Anti-pattern Split** | "Working vs Failing", "찬반", "Bull vs Bear", "장단점" 구조가 있을 때 좌우 2열 |
| **Top Links Panel** | 항상 ON. 사이드바 형태로 |

❌ **Mermaid 마인드맵은 사용 금지** — 정보 밀도가 낮고 가독성이 떨어진다고 검증됨. 카테고리 구조가 필요하면 클러스터 카드의 컬러 칩이나 ECharts sunburst/treemap을 쓸 것.

판단 결과를 한 줄 메모로 사용자에게 알림 (예: "클러스터 7개 + 날짜 이벤트 12건 + 가격 데이터 4개 인덱스 감지 → cards + timeline-with-overlay + split 패널 사용").

### 토픽 카테고리 분류 → 모듈 프리셋 (강제)

먼저 토픽을 아래 5개 카테고리 중 하나로 분류한 뒤, 해당 프리셋을 **기본값으로 강제 적용**한다. 명백히 안 맞는 모듈만 끄고, **모듈 조합을 새로 발명하지 말 것**. 신규 토픽이 어디에도 안 맞으면 가장 가까운 카테고리 + Concept 프리셋을 fallback으로.

| 카테고리 | 트리거 예시 | 모듈 프리셋 |
|---------|------------|------------|
| 📈 **Finance/Macro** | 주식, 환율, 원자재, 거시 지표, 어닝, 코인 | `big-numbers` + `cards` + **`timeline (가격 라인 오버레이)`** + `split (bull/bear)` + `source-chart` + `top-links` |
| 🚀 **Product/Tech Release** | AI 모델, SaaS 출시, 스타트업 라운드, 디바이스 | `big-numbers` + `cards` + **`timeline (swimlane)`** + `top-links` + `source-chart` |
| 🎨 **Trend/Culture/Fashion** | 패션, 음악, 밈, 라이프스타일, 콘텐츠 소비 | `hero-stat-strip (선택)` + `cards (날짜 배지 inline)` + **`split (IN/OUT)`** + `top-links` + `source-chart` <br>❌ **타임라인 OFF** |
| 🏛️ **Policy/Regulation/Election** | 법안, 규제, 선거, 외교, 분쟁 | `cards` + **`timeline (이벤트 순)`** + `split (찬/반)` + `source-chart` + `top-links` |
| 📚 **Concept/Methodology/Role** | "AI PM이란", 디자인 시스템, 엔지니어링 패턴, 학습 분야 | `cards (큰 카드)` + **`split (패턴/안티패턴)`** + `top-links` + `source-chart` <br>❌ **타임라인 OFF, big-numbers OFF** |

**공통 add-on 규칙**: 카테고리와 무관하게, 핵심 수치(가격·점유율·매출·마감일·과태료·KPI 등)가 **5개 이상** 수집되면 `big-numbers` 자동 ON. 추가 시 한 줄 사유 출력 의무 (예: "Policy 프리셋 + big-numbers 추가: 마감일·과태료 수치 6개").

**판단 메모 형식 (사용자에게 한 줄 알림)**:
`"카테고리: Trend/Culture → 프리셋 적용: cards + split(IN/OUT) + top-links + source-chart (타임라인 OFF)"`

프리셋에서 벗어나려면 한 줄 사유를 함께 출력할 것 (예: "Finance지만 가격 데이터 수집 실패 → timeline을 swimlane으로 폴백").

### Step 4 — HTML 생성
- `templates/dashboard.html` 템플릿을 Read
- 자리표시자: `{{TITLE}}`, `{{TOPIC}}`, `{{DATE}}`, `{{WINDOW}}`, `{{BIG_NUMBERS_HTML}}`, `{{TLDR_HTML}}`, `{{CLUSTERS_HTML}}`, `{{TIMELINE_EVENTS_JS}}` (events 배열 JS literal), `{{TIMELINE_SERIES_JS}}` (가격/지표 라인 시리즈 JS literal — 없으면 빈 배열), `{{TIMELINE_DATES_JS}}` (x축 날짜 배열), `{{SOURCES_DATA}}`, `{{PATTERNS_HTML}}`, `{{TOP_LINKS_HTML}}`, `{{COVERAGE_HTML}}`
- 사용하지 않기로 한 모듈의 섹션은 `<section style="display:none">` 처리
- Tailwind CDN + ECharts CDN (`echarts@5.5.0`) + Chart.js CDN으로 동작. 네트워크 차단 시에도 본문 텍스트는 가독성 유지
- **타임라인 규칙**:
  - 이벤트는 `{ date, type: 'bull'|'bear'|'macro'|'asia'|'launch'|'milestone', title, detail }` 객체로 통일
  - 가격/지수 시계열이 있으면 시작일=100 정규화한 라인 위에 이벤트 마커 오버레이 (가장 변동성 큰 라인에 마커 부착)
  - 가격이 없으면 카테고리 스윔레인(`yAxis: {type:'category'}`)으로 그룹화
  - 데이터줌 슬라이더 하단, 십자 axisPointer, 호버 시 해당 날짜 이벤트 카드를 툴팁에 포함
  - 색상: bull `#10b981`, bear `#f43f5e`, macro `#6366f1`, asia `#f59e0b`, launch `#a78bfa`, milestone `#60a5fa`
- 저장 경로: `~/Documents/htmls/{slug}-{YYYY-MM-DD}.html` — 예시 기본값이며 사용자가 다른 폴더를 지정할 수 있다. 숨김/도구 폴더(점으로 시작하는 경로)는 일부 환경에서 브라우저 열기가 제한되니 일반 문서 폴더를 권장

### Step 5 — 마크다운 사본 (선택) + 오픈
- **선택 단계:** 개인 노트/위키 시스템을 쓰고 있다면 마크다운 사본을 남겨 두면 좋다
  - frontmatter 예시: `title`, `topic`, `date`, `window`, `dashboard_path` (HTML 절대경로), `sources`
  - body: 수집 결과 텍스트 그대로 + 맨 위에 HTML 대시보드 경로 링크
  - 노트 시스템에 인덱싱 절차가 있으면 그 절차를 따른다
- HTML 폴더가 없으면 `mkdir -p`
- 사용자에게 산출 경로를 출력하고, HTML을 브라우저로 자동 오픈할지 묻기 (일부 환경은 `file://`를 차단하므로 로컬 HTTP 서버 + localhost 오픈이 안전)

## Output contract

마지막 응답은 다음 구조:

```
✅ Dashboard 생성 완료

📊 HTML: ~/Documents/htmls/{slug}-{date}.html
📝 노트 사본: (개인 노트 시스템에 저장한 경우 그 경로)

활성 모듈: big-numbers, cards, echarts-timeline (가격 오버레이), split-patterns, source-chart, top-links
스킵 모듈: -

[브라우저로 열까요? y/n]
```

## Notes

- HTML은 반드시 **self-contained** — CDN 차단 환경 대비해 텍스트 콘텐츠는 CSS 없이도 가독성 유지
- 인용 링크는 절대 fabricate 금지 — last30days/WebSearch가 반환한 것만 사용
- HTML 생성 시 `os.path.expanduser` 대신 `$HOME` 절대경로 사용
- 토픽 slug 생성: 영문/숫자/하이픈만, 한글은 음차 대신 영문 키워드로 LLM이 요약 (예: "AI 네이티브 제품 PM" → `ai-native-product-pm`)
- 가격/지표 데이터는 보도 기준 근사값임을 차트 하단에 명시 (트레이딩용 아님)
- 타임라인 이벤트 12개 이하 권장. 너무 많으면 카테고리 묶어 클러스터링하거나 split 패턴으로 분리
