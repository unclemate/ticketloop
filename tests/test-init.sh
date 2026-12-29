#!/usr/bin/env bash
# init.sh 测试：preflight / 写盘 / 幂等 / label 预检（mock gh shim，零第三方依赖）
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
sandbox() { # <名> → 带 origin remote 的目标项目目录
  local d="$WORK/t-$1"; mkdir -p "$d"; git -C "$d" init -q
  git -C "$d" remote add origin "git@github.com:acme/app.git"
  echo "$d"
}

# 1. preflight：gh 鉴权失败 → 非零退出且零写盘（Review Focus 2）
new_case
export GH_MOCK_AUTH_FAIL=1
d=$(sandbox pf)
assert_fail bash -c "cd '$d' && '$ROOT/init.sh' --skip-wizard < /dev/null"
[ ! -e "$d/ticketloop" ] || fail "preflight must precede any write"
PASS=$((PASS + 1)); echo "ok: preflight precedes any write"
unset GH_MOCK_AUTH_FAIL

# 2. 正常跑：文件落位 + AGENTS.md 片段（Review Focus 1 的确认创建路径）
new_case
d=$(sandbox normal)
( cd "$d" && printf 'y\n\n\n' | "$ROOT/init.sh" ) >/dev/null
for f in WORKFLOW.md scripts/gh/lib.sh project.yml guardlist.md; do
  [ -f "$d/ticketloop/$f" ] || fail "missing ticketloop/$f"
done
PASS=$((PASS + 1)); echo "ok: files installed"
assert_contains "$(cat "$d/AGENTS.md")" "ticketloop:start" "agents snippet appended"

# 3. 双跑幂等：片段不翻倍 + 用户 project.yml 不被覆盖（Review Focus 3）
sed -i 's/^build_cmd: .*/build_cmd: "custom-build"/' "$d/ticketloop/project.yml"
( cd "$d" && "$ROOT/init.sh" --skip-wizard < /dev/null ) >/dev/null
n=$(grep -c 'ticketloop:start' "$d/AGENTS.md")
assert_eq "$n" "1" "snippet not duplicated on rerun"
assert_contains "$(cat "$d/ticketloop/project.yml")" "custom-build" "user project.yml preserved"

# 4. label 预检：缺失 → 交互确认 y → labels-setup 幂等创建（Review Focus 1）
new_case
d=$(sandbox labels)
( cd "$d" && printf 'y\n' | "$ROOT/init.sh" ) >/dev/null
assert_contains "$(cat "$GH_MOCK_LOG")" "--force" "labels created idempotently after confirm"

# 5. --skip-wizard + label 已齐 → 全程非交互（stdin 关死也不挂起/不提问）
new_case
d=$(sandbox ready)
printf 'todo\nin-progress\ndone\n' > "$GH_MOCK_STATE/labels"
( cd "$d" && "$ROOT/init.sh" --skip-wizard < /dev/null ) >/dev/null
PASS=$((PASS + 1)); echo "ok: skip-wizard fully non-interactive"

echo "$PASS checks passed"
