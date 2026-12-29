#!/usr/bin/env bash
# 插件结构断言（仓根即发布根，spec I6）：JSON 合法 / command 引用插件内手册 / skill frontmatter / 无 org 残留
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$(pwd)
source tests/helpers.sh

# 1. plugin.json JSON 合法
python3 -m json.tool .claude-plugin/plugin.json >/dev/null
PASS=$((PASS + 1)); echo "ok: plugin.json valid JSON"

# 2. command 引用插件根的 content 手册（随插件分发，非源码树相对路径）
CMD=$(cat commands/ticketloop.md)
assert_contains "$CMD" '${CLAUDE_PLUGIN_ROOT}/content/WORKFLOW.md' "command references bundled manual"
assert_contains "$CMD" '${CLAUDE_PLUGIN_ROOT}/content/guardlist.md' "command references guard list"

# 3. skill frontmatter
SK=$(cat skills/ticketloop/SKILL.md)
case "$SK" in
  ---*) : ;;
  *) fail "SKILL.md missing frontmatter block" ;;
esac
echo "$SK" | grep -q '^name:' || fail "SKILL.md missing name:"
echo "$SK" | grep -q '^description:' || fail "SKILL.md missing description:"
PASS=$((PASS + 2)); echo "ok: skill frontmatter (name+description)"

# 4. 手册在插件根可达（仓根即发布根）
[ -f content/WORKFLOW.md ] || fail "content/WORKFLOW.md missing at plugin root"
PASS=$((PASS + 1)); echo "ok: manual bundled at plugin root"

# 5. 去 org 化（出货文件；docs/superpowers/ 为内部 spec/plan 元文档，排除）
hits=$(grep -rn 'tokenmt' content/ scripts/ commands/ skills/ README.md README.en.md docs/comparison.md docs/faq.md docs/migration-from-tokenhub.md extensions/ examples/ 2>/dev/null || true)
[ -z "$hits" ] || fail "org hardcode found: $hits"
PASS=$((PASS + 1)); echo "ok: no org hardcode in shipped files"

# 6. 终审 C1：手册脚本/资产路径统一 <ticketloop>/ 前缀（裸 scripts/gh/ 在 B/A 形态均 127）
WF=$(cat content/WORKFLOW.md)
bare=$(echo "$WF" | grep -n 'scripts/gh/\|brief-templates/\|content/appendix-examples' | grep -v '<ticketloop>' || true)
[ -z "$bare" ] || fail "C1: manual has un-prefixed asset paths: $bare"
PASS=$((PASS + 1)); echo "ok: C1 manual paths all <ticketloop>/ prefixed"

# 7. 终审 C2：feature 分支在阶段 3 前置创建（阶段 5 commit+push 前有分支可用）
stage3=$(echo "$WF" | awk '/^### 阶段 3：/{f=1} /^### 阶段 3.5/{f=0} f')
assert_contains "$stage3" "worktree" "C2 worktree created before spec/plan commit"
stage7=$(echo "$WF" | awk '/^### 阶段 7：/{f=1} /^### 阶段 7.5/{f=0} f')
assert_contains "$stage7" "复用" "C2 stage 7 reuses existing worktree"

echo "$PASS checks passed"
