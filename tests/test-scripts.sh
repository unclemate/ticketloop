#!/usr/bin/env bash
# scripts/gh 单元测试（mock gh shim，零第三方依赖）
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$(pwd)
source tests/helpers.sh

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export GH_MOCK_LOG="$WORK/gh.log"; export GH_MOCK_STATE="$WORK/state"
mkdir -p "$GH_MOCK_STATE"; : > "$GH_MOCK_LOG"
make_mock_gh "$WORK/bin"
export PATH="$WORK/bin:$PATH"

new_case() { rm -rf "$GH_MOCK_STATE"; mkdir -p "$GH_MOCK_STATE"; : > "$GH_MOCK_LOG"; }
repo_fixture() { # <名> <origin-url（空=不设 remote）> → 目录路径
  local d="$WORK/git-$1"; mkdir -p "$d"; git -C "$d" init -q
  [ -n "${2:-}" ] && git -C "$d" remote add origin "$2"
  echo "$d"
}
lib_probe() { # <cwd> [resolve_repo 的参数...] → "REPO_FULL,SHIFTED"
  local d="$1"; shift
  ( cd "$d" && bash -c "source '$ROOT/scripts/gh/lib.sh'; resolve_repo \"\$@\" >/dev/null 2>&1; echo \"\$REPO_FULL,\$SHIFTED\"" _ "$@" )
}

# --- resolve_repo（lib.sh）---

d=$(repo_fixture ssh "git@github.com:acme/app.git")
assert_eq "$(lib_probe "$d")" "acme/app,0" "resolve ssh url"

d=$(repo_fixture https "https://github.com/acme/app.git")
assert_eq "$(lib_probe "$d")" "acme/app,0" "resolve https url"

mkdir -p "$WORK/plain"   # 非 git 目录
assert_eq "$(lib_probe "$WORK/plain" --repo acme/other)" "acme/other,2" "flag wins, no remote probe"

d=$(repo_fixture noremote "")
assert_fail bash -c "cd '$d' && source '$ROOT/scripts/gh/lib.sh' && resolve_repo ''" "no remote fails loud"

# --- issue-start.sh ---

new_case
d=$(repo_fixture main "git@github.com:acme/app.git")
echo CLOSED > "$GH_MOCK_STATE/issue-3-state"
( cd "$d" && "$ROOT/scripts/gh/issue-start.sh" 3 ) >/dev/null
assert_contains "$(cat "$GH_MOCK_LOG")" "issue reopen 3" "closed issue reopened"
assert_contains "$(cat "$GH_MOCK_LOG")" "--add-label in-progress" "in-progress added"

new_case
touch "$GH_MOCK_STATE/edit-fail-once"
( cd "$d" && "$ROOT/scripts/gh/issue-start.sh" 4 ) >/dev/null
last_edit=$(grep 'issue edit' "$GH_MOCK_LOG" | tail -1)
assert_contains "$(grep -c 'issue edit' "$GH_MOCK_LOG")" "2" "combined edit failed once then fallback"
assert_not_contains "$last_edit" "--remove-label" "fallback adds label only"

# --- issue-close.sh ---

new_case
mkdir -p "$d/docs/superpowers/handoffs" && touch "$d/docs/superpowers/handoffs/issue5-cp1.md"
assert_fail bash -c "cd '$d' && '$ROOT/scripts/gh/issue-close.sh' 5" "close without summary fails"

new_case
echo "摘要内容" > "$WORK/summary.md"
echo OPEN > "$GH_MOCK_STATE/issue-5-state"
( cd "$d" && "$ROOT/scripts/gh/issue-close.sh" 5 "$WORK/summary.md" ) >/dev/null
L=$(cat "$GH_MOCK_LOG")
assert_contains "$L" "issue comment 5" "summary commented"
assert_contains "$L" "issue close 5" "issue closed"
assert_contains "$L" "--add-label done" "done label added"

new_case
mkdir -p "$d/docs/superpowers/handoffs"   # 目录存在但无本单 handoff
assert_fail bash -c "cd '$d' && '$ROOT/scripts/gh/issue-close.sh' 6 '$WORK/summary.md'" "missing handoff fails loud"
ALLOW_NO_HANDOFF=1 bash -c "cd '$d' && '$ROOT/scripts/gh/issue-close.sh' 6 '$WORK/summary.md'" >/dev/null
PASS=$((PASS + 1)); echo "ok: ALLOW_NO_HANDOFF bypass works"

# --- pr-body-check.sh ---

new_case
printf '## TL;DR\n正文\n\n## 配套关系\n无配套方\n' > "$GH_MOCK_STATE/pr-7-body"
( cd "$d" && "$ROOT/scripts/gh/pr-body-check.sh" 7 ) >/dev/null
PASS=$((PASS + 1)); echo "ok: pr body with section passes"

new_case
printf '## TL;DR\n正文\n' > "$GH_MOCK_STATE/pr-8-body"
assert_fail bash -c "cd '$d' && '$ROOT/scripts/gh/pr-body-check.sh' 8" "pr body missing section fails"

# --- pr-watch.sh ---

new_case
echo MERGED > "$GH_MOCK_STATE/pr-9-state"
out=$( cd "$d" && "$ROOT/scripts/gh/pr-watch.sh" 9 600 )
assert_contains "$out" "merged" "pr-watch reports merged immediately"

# --- labels-setup.sh ---

new_case
( cd "$d" && "$ROOT/scripts/gh/labels-setup.sh" ) >/dev/null
( cd "$d" && "$ROOT/scripts/gh/labels-setup.sh" ) >/dev/null   # 双跑幂等
creates=$(grep 'label create' "$GH_MOCK_LOG")
n=$(printf '%s\n' "$creates" | grep -c 'label create')
assert_eq "$n" "6" "default label set created on both runs (3 x 2)"
noinforce=$(printf '%s\n' "$creates" | grep -vc -- '--force' || true)
assert_eq "$noinforce" "0" "every label create is idempotent (--force)"

# 11. 脚本带 -R flag 调用（非 git 目录也不探测 remote）——flag 值必须传到 resolve_repo
new_case
( cd "$WORK/plain" && "$ROOT/scripts/gh/labels-setup.sh" -R other/repo ) >/dev/null
L=$(cat "$GH_MOCK_LOG")
assert_contains "$L" "-R other/repo" "flag value reaches gh through script"

echo "$PASS checks passed"

# --- 终审 I5/I6/I8 回归 ---

# 12. I5：handoffs 目录不存在 = handoff 缺失 → fail loud（原 -d guard 漏洞）
new_case
d2=$(repo_fixture nohandoff "git@github.com:acme/app.git")
assert_fail bash -c "cd '$d2' && '$ROOT/scripts/gh/issue-close.sh' 12 '$WORK/summary.md'" "no handoffs dir at all fails"

# 13. I6：close 后 label 卫生失败 → 非零退出（禁静默成功）
new_case
touch "$GH_MOCK_STATE/edit-fail-once"
echo OPEN > "$GH_MOCK_STATE/issue-13-state"
assert_fail bash -c "cd '$d' && '$ROOT/scripts/gh/issue-close.sh' 13 '$WORK/summary.md'" "label hygiene failure fails loud"

# 14. I6：已关闭单据重跑 → 幂等补做 label 卫生后退出 0
new_case
echo CLOSED > "$GH_MOCK_STATE/issue-14-state"
mkdir -p "$d/docs/superpowers/handoffs" && touch "$d/docs/superpowers/handoffs/issue14-cp1.md"
out=$( cd "$d" && "$ROOT/scripts/gh/issue-close.sh" 14 "$WORK/summary.md" )
assert_contains "$(cat "$GH_MOCK_LOG")" "issue edit 14" "closed rerun still does label hygiene"
assert_contains "$out" "closed" "closed rerun exits cleanly"

# 15. I8：pr-watch 查询失败 → 非零退出 + 原因（禁永久静默轮询）
new_case
export GH_MOCK_PR_VIEW_FAIL=1
assert_fail bash -c "cd '$d' && '$ROOT/scripts/gh/pr-watch.sh' 15 600" "pr-watch query failure fails loud"
unset GH_MOCK_PR_VIEW_FAIL

echo "$PASS checks passed"
