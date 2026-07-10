#!/usr/bin/env python3
"""
한국어 품질 게이트 evaluator.
사람이 쓴 한국어 문서/메시지에서 AI 번역체·어색한 표현을 기계로 검출한다.

사용법:
  python3 check_korean.py <file.md | file.txt>      # 파일 검사
  cat draft.txt | python3 check_korean.py -          # stdin 검사
  python3 check_korean.py --confluence <pageId>      # Confluence storage 본문 검사
                                                       (env: JIRA_BASE_URL/JIRA_EMAIL/JIRA_API_TOKEN)

종료코드 0 = PASS, 1 = FAIL (CI/hook 연동용).
코드블록(``` ```), 인라인 코드(`...`), <code>..</code>, URL은 검사에서 제외한다.
"""
import sys, re, os, json

# --- 룰 정의 (발견될 때마다 여기에 누적한다) ---

# R3: 번역 가능한 영어 약어 — 한국어 문장에 그대로 박히면 위반.
# 기술 표준어(useQuery/Suspense/ts-pattern/FSD/styled 등)·고유명사·코드는 제외 대상이라 여기 안 넣는다.
BAN_ABBR = [
    "default예요","default로","default가","default를","default인",   # 기본값
    "wrapper","side-effect","dead branch","exhaustive 체크","exhaustive는",
    "JSX다움","트리거까지","트리거합","fetch하","prefetch 없이",
]
# R4/R5: 번역투 술어·군더더기
BAN_TRANS = [
    "를 필요로","을 필요로","가능하게 한","에 대하여","에 대한 검증",
    "함에 있어","하는 것이 가능","정합성이 깨","에 있어서","를 제공한다",
    "이 진행된다","를 수행한다","을 수행한다","에 위치한다","를 진행한다",
    "자동 발생","으로 인해 발생","에 의해",
]
# R4b: 명사쌓기 + 영어식 술어 ("<추상명사 덩어리>로 봅니다/다뤄요")
BAN_NOUN = [
    "문제로 봅니다","문제로 다뤄요","문제로 본다","로 봅니다.","문제로 접근",
]
# R7: 어색한 한국어 표현 (직역은 아니나 부자연스러움)
BAN_AWK = [
    "공존이에요","공존합니다","의 위상","코드 = ",   # 정의식 "A = B"
    "에 다름 아니","라 할 수 있다","임에 틀림없",
    # 부정형 군더더기: 앞에서 한 말을 부정형으로 한 번 더 반복 (예: "같이 반영돼서 따로 놀 일이 없어요")
    "따로 놀 일이 없","따로 놀 일은 없","어긋날 일이 없","어긋날 일은 없",
    # 콜론식 도입 (영어 "My answer:" / "Key:" 직역) — 한국어는 "그래서 ~한다"로 풀어쓴다
    "내 답:","나의 답:","내 결론:","핵심:","답은:","결론:",
    # 동작 부정 직역 (don't stop / doesn't fail 류) — "멈추지 않는다"보다 "거기서 멈추지 않고 ~한다"
    "멈추지 않는다","멈추지 않습니다","포기하지 않는다",
    # 일상 영어 단어를 억지 순화 (filter → 거르기) — 평소 대화에서 쓰는 말 그대로 "필터"
    "거르기","걸러내기를","거를 수단",
]

ALL_RULES = [("약어잔존",BAN_ABBR),("번역투",BAN_TRANS),("명사쌓기",BAN_NOUN),("어색표현",BAN_AWK)]

def strip_code(text):
    text = re.sub(r'```.*?```', '', text, flags=re.S)        # fenced code
    text = re.sub(r'`[^`]+`', '', text)                       # inline code
    text = re.sub(r'<code>.*?</code>', '', text, flags=re.S)  # html code
    text = re.sub(r'<ac:structured-macro[^>]*ac:name="code".*?</ac:structured-macro>', '', text, flags=re.S)
    text = re.sub(r'https?://\S+', '', text)                  # urls
    return text

def to_plain(text):
    # Confluence storage / html → 텍스트
    # 블록 경계 태그(h*/p/li/td/th/tr/table/ul/ol/div/br)는 개행으로 — 그래야
    # 제목과 표 헤더처럼 따로 떨어진 단어가 우연히 인접 중복으로 오탐되지 않는다.
    text = re.sub(r'</?(h[1-6]|p|li|td|th|tr|table|tbody|thead|ul|ol|div|br)\b[^>]*>', '\n', text)
    text = re.sub(r'<[^>]+>', ' ', text)  # 나머지 인라인 태그는 공백
    for a,b in [("&quot;",'"'),("&mdash;","—"),("&middot;","·"),("&lt;","<"),("&gt;",">"),("&amp;","&")]:
        text = text.replace(a,b)
    return text

def evaluate(raw):
    body = strip_code(raw)
    plain = to_plain(body)
    fails = []
    # R1 인접 단어 중복 ("사내 사내") — 같은 줄 안의 공백/탭만 본다.
    # 개행(블록 경계)을 넘는 우연한 인접은 중복이 아니므로 \s 대신 [ \t] 사용.
    for m in re.findall(r'([가-힣]{2,})[ \t]+\1\b', plain):
        fails.append(("인접중복", f"{m} {m}"))
    # R2 문단/문장 통째 중복은 호출측(문서 단위)에서 별도 — 여기선 약어/표현만
    for label, kws in ALL_RULES:
        for kw in kws:
            if kw in plain:
                fails.append((label, kw))
    return fails

def fetch_confluence(pid):
    import urllib.request, base64
    base=os.environ["JIRA_BASE_URL"].rstrip("/")
    auth=base64.b64encode(f'{os.environ["JIRA_EMAIL"]}:{os.environ["JIRA_API_TOKEN"]}'.encode()).decode()
    req=urllib.request.Request(f"{base}/wiki/rest/api/content/{pid}?expand=body.storage")
    req.add_header("Authorization",f"Basic {auth}"); req.add_header("Accept","application/json")
    return json.load(urllib.request.urlopen(req))["body"]["storage"]["value"]

def main():
    args=sys.argv[1:]
    if not args:
        print(__doc__); sys.exit(2)
    if args[0]=="--confluence":
        raw=fetch_confluence(args[1])
    elif args[0]=="-":
        raw=sys.stdin.read()
    else:
        raw=open(args[0],encoding="utf-8").read()
    fails=evaluate(raw)
    if not fails:
        print("PASS — 한국어 품질 게이트 통과")
        sys.exit(0)
    print(f"FAIL ({len(fails)}건)")
    for label,kw in fails:
        print(f"  - [{label}] '{kw}'")
    sys.exit(1)

if __name__=="__main__":
    main()
