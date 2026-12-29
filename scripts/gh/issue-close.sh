#!/usr/bin/env bash
# gh-issue-close — 回写实施摘要评论 + close（+ done label 卫生；幂等）
# 用法: issue-close.sh [-R owner/repo] <issue-number> [摘要文件]
# handoff 缺失时 fail loud；确认无 handoff 收尾须 ALLOW_NO_HANDOFF=1 显式绕过
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
resolve_repo "$@"; shift "$SHIFTED"
N="${1:?用法: issue-close.sh [-R owner/repo] <issue-number> [摘要文件]}"
SUMMARY_FILE="${2:-}"

# 0. handoff 落盘校验：无匹配文件（含目录不存在）即缺失（CP1/CP2/CP3 brief 落 docs/superpowers/handoffs/，issueNN 命名）
# 确认无 handoff 收尾须 ALLOW_NO_HANDOFF=1 显式绕过
if ! compgen -G "docs/superpowers/handoffs/issue$N-cp*.md" >/dev/null; then
  if [ "${ALLOW_NO_HANDOFF:-0}" != "1" ]; then
    echo "ERROR: docs/superpowers/handoffs/issue$N-cp*.md 不存在——handoff 落盘缺位。" >&2
    echo "补齐 handoff 后重跑；确属无需 handoff 的单据用 ALLOW_NO_HANDOFF=1 重跑。" >&2
    exit 1
  fi
  echo "WARN: 无 handoff（ALLOW_NO_HANDOFF=1 绕过）"
fi

# 1. 摘要必带（关单无摘要 = 阶段 11 违规）
if [ -z "$SUMMARY_FILE" ]; then
  echo "ERROR: 缺摘要文件参数——关单必须回写实施摘要。" >&2
  exit 1
fi

STATE=$(gh issue view "$N" -R "$REPO_FULL" --json state -q .state)
label_hygiene() { gh issue edit "$N" -R "$REPO_FULL" --add-label done --remove-label in-progress,todo; }
if [ "$STATE" = "CLOSED" ]; then
  label_hygiene   # 幂等补做 label 卫生（重跑修复此前失败的置 done）
  echo "[$REPO_FULL#$N] closed（已关闭，label 已核对）"
  exit 0
fi
gh issue comment "$N" -R "$REPO_FULL" --body-file "$SUMMARY_FILE"
gh issue close "$N" -R "$REPO_FULL"
# label 卫生：置 done，清 in-progress/todo 残留——失败即非零退出（fail loud，禁静默成功）
label_hygiene
echo "[$REPO_FULL#$N] closed"
