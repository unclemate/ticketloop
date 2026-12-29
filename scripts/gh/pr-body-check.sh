#!/usr/bin/env bash
# pr-body-check — 校验 PR body 含「## 配套关系」段（阶段 10 建完 PR 即跑，缺则 fail loud）
# 用法: pr-body-check.sh [-R owner/repo] <pr-number>
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
resolve_repo "${1:-}"; shift "$SHIFTED"
N="${1:?用法: pr-body-check.sh [-R owner/repo] <pr-number>}"
BODY=$(gh pr view "$N" -R "$REPO_FULL" --json body -q .body)
if ! grep -q '^## 配套关系' <<<"$BODY"; then
  echo "ERROR: $REPO_FULL#$N 的 PR body 缺「## 配套关系」段（模板硬性段）。补段后重跑。" >&2
  exit 1
fi
echo "[$REPO_FULL#$N] 配套关系段 OK"
