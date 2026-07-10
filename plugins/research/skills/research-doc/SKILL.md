---
name: research-doc
description: "Deep-analyzes a GitHub repo or any doc/webpage URL through 4 lenses (architecture, technique, product, adoptability), writes a markdown master report, and renders a document-style HTML view opened in the browser. GitHub URLs get cloned so the code itself is inspected. Trigger — '/research-doc <URL or request>', '이 레포 분석해줘', '이 깃허브 상세 분석', '이 문서/페이지 분석해서 정리해줘', '<URL> 뜯어봐', 'analyze this repo/doc'."
user-invocable: true
allowed-tools: Bash, Read, Write, Edit, Glob, Grep, Skill, Agent, WebFetch, WebSearch, AskUserQuestion
---

# research-doc

GitHub 레포 또는 일반 문서/웹페이지를 4개 렌즈로 상세 분석 → **마크다운 정본 리포트 + 문서형 HTML 뷰(브라우저 자동 오픈)**.

스킬 이름 뒤에 오는 인자는 URL이든 자연어 요구사항이든 자유. 그걸 보고 트랙을 알아서 정한다.

## When to invoke

- `/research-doc <URL>` 또는 "이 레포/문서 상세 분석", "이 깃허브 뜯어봐"
- 인자에 GitHub URL → GitHub 트랙(clone 후 코드까지), 그 외 URL → Web 트랙

읽기 전용 리서치 스킬이므로(파일을 만들지만 분석·산출물 생성일 뿐, 코드베이스를 바꾸지 않음) 별도 plan 승인 게이트 없이 5단계를 쭉 실행한다.

## Pipeline (5 steps)

### Step 1 — 입력 해석 & 트랙 판별
인자에서 URL을 추출한다.
- `github.com/<owner>/<repo>` 매칭 → **GitHub 트랙**
- 그 외 `http(s)://...` → **Web 트랙**
- URL이 없으면 `AskUserQuestion`으로 분석 대상을 받는다 (또는 자연어 요구사항에서 의도 파악)

자연어 요구사항이 섞여 있으면(예: "보안 관점 위주로") 그 의도를 Step 3 비중에 반영한다.

### Step 2 — 수집

**GitHub 트랙:**
```bash
TMP=$(mktemp -d)
git clone --depth 1 <repo-url> "$TMP/repo"
```
clone한 `$TMP/repo`를 대상으로 **`Agent` 도구를 `subagent_type: "Explore"`로** 띄워 구조·핵심 파일·코드 패턴을 추출한다(프롬프트에 clone 경로를 박아준다). 큰 레포면 breadth "very thorough" 지시. 추출 항목:
- 폴더 구조 / 진입점 / 핵심 모듈
- README·package.json·주요 설정의 요지
- 눈에 띄는 구현 기법·알고리즘·차용할 패턴
- 스타·라이선스·언어 구성(`gh repo view` 또는 README에서)

clone 실패(권한·대형)면 Web 트랙으로 폴백: GitHub API/README/파일트리를 WebFetch.

분석이 끝나면 임시 clone을 정리한다: `rm -rf "$TMP"`.

이후 단계에서 파일명에 쓸 **slug**를 여기서 정한다 = 레포명(또는 문서 제목)을 kebab-case로. 예: `example-org/graphify` → `graphify`.

**Web 트랙:**
- `WebFetch`로 본문을 가져온다. 내용이 얇으면 `WebSearch`로 배경·맥락 보강.
- 문서가 여러 페이지로 흩어져 있으면 핵심 페이지 몇 개를 추가 fetch.

### Step 3 — 4-렌즈 상세 분석
수집물을 아래 4개 관점으로 분석한다. **대상 성격에 따라 비중을 자동 조절** — 코드 레포면 ①②를 두껍게, 일반 문서/랜딩이면 ③④를 두껍게.

| 렌즈 | 본다 |
|------|------|
| ① 아키텍처·구조 | 폴더 구조·핵심 모듈·데이터 흐름·설계 패턴. "어떻게 구성됐나" |
| ② 기술·구현 기법 | 스택·핵심 알고리즘·영리한 구현·**차용할 만한 패턴(명시)**. "여기서 배울 게 뭔가" |
| ③ 제품·컨셉·포지셔닝 | 무엇을 해결·누구를 위한·경쟁우위. "왜 존재하나" |
| ④ 채용·운용 가능성 | 바로 쓸 수 있나·성숙도·문서화·유지보수·라이선스. "내 작업에 바로 쓸 수 있나" |

근거 없는 단정 금지. 코드/문서에서 본 것만 쓰고, 추측은 `[추측]`으로 표시한다.

### Step 4 — 마크다운 정본 작성 (+ 선택: 개인 노트 시스템에 저장)
아래 구조로 `.md` 리포트를 작성한다:

```
# {이름} 분석   (메타: URL · 종류(repo/doc) · 분석일 · 한줄요약)
## 1. 한눈에 (TL;DR)        — 3~5줄
## 2. 아키텍처·구조          ← 렌즈 ①
## 3. 기술·구현 기법          ← 렌즈 ②  (차용 패턴 명시)
## 4. 제품·컨셉·포지셔닝       ← 렌즈 ③
## 5. 채용·운용 가능성         ← 렌즈 ④
## 6. 핵심 인용·링크
## 7. 한 줄 결론
```

**선택 단계:** 개인 노트/위키 시스템(예: 노트 저장용 스킬이나 마크다운 위키)을 쓰고 있다면, 이 정본을 거기에 저장해 두면 좋다. 저장 전에 사용자에게 물어보고, 없으면 HTML 출력 폴더 옆에 md 파일로 두는 것으로 충분하다.

### Step 5 — HTML 뷰 렌더 + 브라우저 오픈
`templates/report.html`을 베이스로, 같은 분석 내용을 문서형 self-contained HTML로 렌더한다.

출력 폴더는 `~/Documents/htmls/`가 예시 기본값 — 사용자가 원하는 폴더로 바꿀 수 있다. 일부 환경에서 `file://`로 여는 HTML을 차단하므로, 로컬 HTTP 서버를 띄워 localhost로 여는 방식을 기본으로 한다:
```bash
mkdir -p ~/Documents/htmls
# (HTML을 ~/Documents/htmls/research-doc-<slug>.html 로 저장)
cd ~/Documents/htmls && python3 -m http.server 8123 --bind 127.0.0.1 &   # 점유 시 다른 포트
open "http://127.0.0.1:8123/research-doc-<slug>.html"   # 기본 브라우저로 열기
```
`<slug>`은 Step 2에서 정한 값. 다 띄운 뒤 사용자에게 정본 md 경로 + HTML URL을 보고하고, 확인이 끝나면 띄운 서버를 정리한다(`kill %1` 또는 해당 PID).

## HTML 템플릿 채우기

`templates/report.html`은 문서형 레이아웃 템플릿이다. 플레이스홀더를 **전부** 치환(남은 `{{...}}`가 없어야 함):
- `{{KIND}}` 상단 배지 (예: `GITHUB REPO` / `DOC` / `LANDING PAGE`)
- `{{TITLE}}` 분석 대상 이름 / `{{ONELINER}}` 한 줄 요약
- `{{META_URL}}` 원본 URL / `{{META_KIND}}` 종류(repo·doc) / `{{META_DATE}}` 분석일
- `{{TLDR}}` TL;DR 문단들 (`<p>...</p>` 여러 개)
- `{{SECTION_ARCH}}` `{{SECTION_TECH}}` `{{SECTION_PRODUCT}}` `{{SECTION_ADOPT}}` 각 렌즈 본문(HTML — `<p>`·`<ul>`·`<pre>`·`.borrow`·`.quote`·`.verdict` 활용)
- `{{LINKS}}` 인용·링크 리스트 (`<li><a href>...</a> <span class="note">설명</span></li>`)
- `{{CONCLUSION}}` 한 줄 결론

차용 패턴·인용·채용판정엔 템플릿의 전용 클래스를 쓴다:
```html
<div class="borrow"><span class="who">차용 패턴</span>이 레포의 X 방식은 Y에 그대로 쓸 수 있다.</div>
<span class="verdict yes">바로 쓸 수 있음</span>  <!-- yes / maybe / no -->
```
소스에 없는 섹션은 비우거나 "해당 없음" 표시. 내용을 발명하지 않는다.

## Common mistakes

- ❌ clone 없이 README만 보고 "상세 분석"이라 부르기 → GitHub 트랙은 코드까지 본다(Explore).
- ❌ HTML을 `file://`로 바로 열기 → 로컬 HTTP 서버 경유가 기본.
- ❌ 4개 렌즈를 기계적으로 동일 비중 → 대상 성격에 맞게 조절.
- ❌ 근거 없는 단정 → 본 것만 쓰고 추측은 `[추측]` 표시.
