---
name: verify
description: Run the project's full verification loop (build + lint + typecheck + test) and attach the actual command output as evidence before claiming anything is done. Auto-detects available gates from package.json scripts (package manager via lockfile), falling back to Makefile/Gradle/Cargo/Go for non-JS projects. Use before every commit, PR, or Generator→Evaluator handoff. Trigger — "/verify", "빌드 확인", "검증해", "핸드오프 전 체크".
---

# Verify

현재 프로젝트에서 실행 가능한 검증 게이트(build·lint·typecheck·test)를 자동으로 찾아 순서대로 돌리고, **각 게이트의 실제 출력과 attempt/base/head/worktree 지문을 증거로 첨부**한다. 이 증거 없이는 "완료"라고 말할 수 없다 — Generator가 Evaluator에게 넘기기 전 반드시 통과해야 하는 자기 검증이다.

## Usage

```
/verify
```

## Step 0: Role, difficulty, and fingerprint

`verify` runs as the verification role. If it is called from `realwork`, inherit its route and difficulty. If it is called standalone, infer difficulty conservatively:

| Difficulty | Use when |
|---|---|
| **low** | Single small change and one obvious gate |
| **standard** | Multi-file change or normal code/docs validation |
| **high** | Broad, risky, security-sensitive, data-sensitive, or architecture-sensitive change |

Before detecting gates, collect and print:

```bash
attempt_id="${REALWORK_ATTEMPT_ID:-$(date -u +%Y%m%dT%H%M%SZ)}"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  base_ref="$(git merge-base HEAD @{upstream} 2>/dev/null || git rev-parse HEAD)"
  head_ref="$(git rev-parse HEAD)"
  worktree_fp="$(
    {
      git status --porcelain=v1 -z
      git diff --binary
      git diff --cached --binary
      git ls-files --others --exclude-standard -z |
        while IFS= read -r -d '' file; do
          printf 'untracked\0%s\0' "$file"
          shasum -a 256 -- "$file"
        done
    } | shasum -a 256 | awk '{print $1}'
  )"
else
  base_ref=nogit
  head_ref=nogit
  worktree_fp="$(REALWORK_ARTIFACT_ROOT="${REALWORK_ARTIFACT_ROOT:-.}" python3 - <<'PY'
import hashlib, os
root = os.path.abspath(os.environ["REALWORK_ARTIFACT_ROOT"])
skip = {".git", "node_modules", ".venv", "__pycache__"}
h = hashlib.sha256()
for current, dirs, files in os.walk(root, topdown=True, followlinks=False):
    dirs[:] = sorted(d for d in dirs if d not in skip)
    for name in sorted(files):
        path = os.path.join(current, name)
        h.update(os.path.relpath(path, root).encode() + b"\0")
        if os.path.islink(path):
            h.update(b"link\0" + os.readlink(path).encode() + b"\0")
            continue
        with open(path, "rb") as artifact:
            for chunk in iter(lambda: artifact.read(1024 * 1024), b""):
                h.update(chunk)
print(h.hexdigest())
PY
)"
fi
printf 'role=verify\ndifficulty=<low|standard|high>\nattempt=%s\nbase=%s\nhead=%s\nworktree=%s\n' "$attempt_id" "$base_ref" "$head_ref" "$worktree_fp"
```

Use `shasum -a 256` so the command works on macOS without GNU coreutils.

## Step 1: Detect the gates

프로젝트 루트에서 무엇이 있는지부터 확인한다. 하드코딩된 명령은 없다 — 있는 것만 돌린다.

### 1a. package.json이 있는 경우 (JS/TS 프로젝트)

먼저 패키지 매니저를 lockfile로 판별한다:

| Lockfile | Runner |
|---|---|
| `yarn.lock` | `yarn <script>` |
| `pnpm-lock.yaml` | `pnpm <script>` |
| `bun.lock` / `bun.lockb` | `bun run <script>` |
| `package-lock.json` (또는 lockfile 없음) | `npm run <script>` |

다음으로 `package.json`의 `scripts`를 읽어 아래 이름의 스크립트가 **있는 것만** 이 순서로 실행 대상에 넣는다:

1. **Build** — `build`
2. **Lint** — `lint`
3. **Typecheck** — `typecheck` 또는 `type-check` 또는 `tsc`. 스크립트가 없어도 `tsconfig.json`이 있으면 `npx tsc --noEmit`으로 대신 돌린다.
4. **Test** — `test` (플레이스홀더 스크립트 — `echo "Error: no test specified"` 류 — 는 게이트로 치지 않고 "없음"으로 보고)

### 1b. package.json이 없는 경우 (폴백, 위에서부터 첫 매치)

| 발견 파일 | 실행 |
|---|---|
| `Makefile` | `make build` / `make lint` / `make test` 중 타깃이 정의된 것만 (`make -n <target>`으로 존재 확인) |
| `gradlew` / `build.gradle(.kts)` | `./gradlew build` (test 포함), lint 태스크가 있으면 함께 |
| `Cargo.toml` | `cargo build` → `cargo clippy` (설치돼 있으면) → `cargo test` |
| `go.mod` | `go build ./...` → `go vet ./...` → `go test ./...` |
| `pyproject.toml` | 설정된 도구 기준 (예: `ruff check`, `mypy`, `pytest` — 프로젝트 설정에 선언된 것만) |

아무것도 못 찾으면: 실행할 게이트가 없다고 **명시적으로 보고**하고, 사용자에게 검증 명령을 물어본다. 조용히 "통과"로 치지 않는다.

## Step 2: Run all detected gates

감지된 게이트를 순서대로 **전부** 실행한다. 첫 실패에서 멈추지 않는다 — 에러를 모두 수집한다. 각 게이트의 출력 끝부분(에러가 있으면 에러 전문)을 보존한다.

```bash
# 예: yarn.lock이 있고 build/lint 스크립트 + tsconfig.json이 있는 경우
yarn build 2>&1 | tail -20
yarn lint 2>&1 | tail -20
npx tsc --noEmit 2>&1 | tail -30
```

## Step 2.5: Bind evidence to the post-gate state

게이트가 끝난 뒤 Step 0과 같은 알고리즘으로 fingerprint를 다시 계산한다. 첫 값은 `pre_worktree`, 마지막 값은 `post_worktree`로 보고한다. 검증 명령이 선언된 build output만 만들었다면 PASS 증거는 **post** fingerprint에 묶는다. source, config, test input 또는 다른 비선언 파일이 바뀌었다면 결과는 stale이다. 원인을 확인하고 관련 게이트를 다시 실행한다. 보고서 작성 뒤 파일을 수정하면 이전 sign-off는 무효다.

## Step 3: Report results

```
## Verification Report

### Fingerprint
role=verify
difficulty=<low|standard|high>
attempt=<id>
base=<sha|nogit>
head=<sha|nogit>
pre_worktree=<sha256>
post_worktree=<sha256>
state_change=<none|declared generated outputs|unexpected; gates rerun>

### Build
✅ PASS  |  ❌ FAIL  |  ➖ 없음 (게이트 미감지)
[error output if any]

### Lint
✅ PASS  |  ❌ FAIL  |  ➖ 없음
[error output if any]

### Typecheck
✅ PASS  |  ❌ FAIL  |  ➖ 없음
[error output if any]

### Test
✅ PASS  |  ❌ FAIL  |  ➖ 없음
[error output if any]

### Summary
- All pass → Hand off to Evaluator
- Any fail → Fix before handoff
```

## Step 4: Fix failures

If any check fails:
- Fix only what's failing — do not refactor passing code
- Re-run only the failed check to confirm fix
- Re-run all detected gates once everything is fixed

## Step 5: Confirm readiness

Only after all detected gates pass:
> "Verification complete. Ready for Evaluator."

## Rules

- **출력이 증거다.** 게이트를 실제로 돌린 출력 없이 "통과했을 것"이라고 말하지 않는다.
- Never skip a check because "it's probably fine"
- Never hand off to Evaluator with a known build/lint/type error
- If a pre-existing error exists that is unrelated to current changes, note it explicitly rather than hiding it
- 게이트가 하나도 감지되지 않은 프로젝트에서 "PASS"를 선언하지 않는다 — "검증 게이트 없음"이라고 사실대로 보고한다
