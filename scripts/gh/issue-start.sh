#!/usr/bin/env bash
# gh-issue-start — 把 GitHub issue 标记为开发中（reopen + in-progress label；幂等）
# 用法: issue-start.sh [-R owner/repo] <issue-number>
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
resolve_repo "${1:-}"; shift "$SHIFTED"
N="${1:?用法: issue-start.sh [-R owner/repo] <issue-number>}"
command -v gh >/dev/null || { echo "gh CLI 未安装" >&2; exit 1; }
STATE=$(gh issue view "$N" -R "$REPO_FULL" --json state -q .state)
if [ "$STATE" = "CLOSED" ]; then gh issue reopen "$N" -R "$REPO_FULL"; fi
# label 统一裸名（todo/in-progress/done）；组合编辑失败（label 可能未建）→ 回退单独 add
gh issue edit "$N" -R "$REPO_FULL" --add-label in-progress --remove-label done 2>/dev/null \
  || gh issue edit "$N" -R "$REPO_FULL" --add-label in-progress
echo "[$REPO_FULL#$N] in-progress"
