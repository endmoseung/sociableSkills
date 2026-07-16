# sociableSkills

몇 달간 매일 굴리며 다듬은 Claude Code 스킬 모음입니다. 플러그인 마켓플레이스로 묶어서, 필요한 묶음만 골라 설치할 수 있습니다.

[sociableWiki](https://github.com/endmoseung/sociableWiki)(MCP 서버를 동봉한 공개 지식 저장소)의 자매 프로젝트입니다. sociableWiki가 *지식*을 공개한다면, sociableSkills는 *도구*를 공개합니다.

## 설치

```bash
claude plugin marketplace add endmoseung/sociableSkills
```

원하는 플러그인만 골라 설치합니다:

```bash
claude plugin install korean-quality@sociable-skills
```

## 플러그인

| 플러그인 | 스킬 | 하는 일 | 필요한 것 |
|---|---|---|---|
| **korean-quality** | `awesome-korean`, `korean-natural`, `korean-quality-gate` | AI가 쓴 한국어에서 번역투를 잡아 고칩니다. 패턴 기반 스크립트 판정과 LLM 자가 검토를 함께 돌려서, 사람이 읽을 한국어를 내보내기 전에 통과시키는 게이트입니다. | Python 3 |
| **workflow** | `realwork`, `worth-it`, `verify`, `think`, `handoff` | 작업을 규율 있게 굴립니다. 난이도와 역할을 정한 계획→구현→신선한 읽기 전용 평가 루프, "애초에 할 가치가 있나" 검증, 완료 선언 전 지문이 붙은 증거 확보, 신중한 사고 프로토콜, 세션 인수인계 메모까지. | — |
| **research** | `ultraresearch`, `research-doc`, `research-dashboard`, `persona-builder` | 깊이 있는 리서치 도구들입니다. 다중 에이전트 리서치와 주장 검증, 레포·URL 심층 분석, HTML 대시보드, 근거 기반 페르소나 연기를 담았습니다. | [last30days](https://github.com/mvanhorn/last30days-skill) (대시보드용, 선택) |
| **sessions** | `sessions`, `session-gc`, `session-note` | Claude Code 세션 여러 개를 병렬로 쓸 때의 운영 도구입니다. 어느 세션이 어느 브랜치를 잡고 있는지 보여주는 대시보드, 브랜치별 메모, 정리 후보 브랜치 목록을 제공합니다. 추적 스크립트를 함께 담았습니다. | — |
| **tokens** | `monthtoken`, `tokenreport` | 토큰을 얼마나 쓰는지 보여줍니다. ccusage로 월별 집계를 내고, 로컬 세션 로그로 HTML 리포트를 만듭니다. | Node (npx), Python 3 |
| **wiki** | `getwiki`, `setwiki`, `learn`, `meeting-digest`, `getHarness`, `llm-watch`, `write` | 스스로 채워지는 개인 위키 루프입니다. 지식을 검색하고 저장하며, 세션에서 배운 패턴과 회의에서 확정한 결정을 남기고, LLM 동향을 추적하고, 초안을 내 목소리로 다듬습니다. | [@tobilu/qmd](https://github.com/tobi/qmd) (`npm i -g @tobilu/qmd`), 없으면 ripgrep으로 동작 |
| **review** | `code-review-split` | 큰 PR을 의존 관계에 따라 나눠 읽고, 다른 검토자가 지적을 다시 확인한 뒤 리뷰 초안이나 댓글을 만듭니다. | GitHub PR은 GitHub CLI, 병렬 작업자를 지원하는 에이전트 실행 환경 |

대부분의 스킬 본문은 한국어로 쓰여 있습니다. 한국어 사용 개발자가 매일 쓰면서 만든
도구이기 때문입니다. 여러 언어권에서 함께 쓰는 공개 workflow는 영어로 작성할 수
있습니다. frontmatter 설명은 항상 영어로 씁니다.

## 왜 만들었나

여기 담긴 스킬은 이 레포를 위해 쓴 게 아니라, 실제로 매일 쓰면서 살아남은 것들입니다. 관통하는 원칙은 이렇습니다.

- **주장보다 증거.** `verify`와 `realwork`는 명령 출력과 attempt/base/head/worktree 지문 없이 "완료"라고 말하지 못하게 막습니다.
- **감이 아니라 게이트.** `korean-quality-gate`는 "이 한국어 자연스러운가?"를 기계적인 PASS/FAIL로 바꿉니다.
- **결정도 작업이다.** `worth-it`은 코드를 만들기 전에 만들 가치부터 따집니다.
- **지식은 쌓여야 한다.** `wiki` 루프는 에이전트가 배운 것을 다음 세션이 검색할 수 있는 곳에 남기게 합니다.

## 라이선스

MIT
