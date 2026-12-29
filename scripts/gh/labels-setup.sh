#!/usr/bin/env bash
# labels-setup — 幂等创建流程 label（缺省集：todo / in-progress / done）
# 用法: labels-setup.sh [-R owner/repo] [label...]
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
resolve_repo "${1:-}"; shift "$SHIFTED"
LABELS=("$@")
[ ${#LABELS[@]} -eq 0 ] && LABELS=(todo in-progress done)
for l in "${LABELS[@]}"; do
  gh label create "$l" -R "$REPO_FULL" --force >/dev/null   # --force：已存在则更新，幂等
done
echo "[$REPO_FULL] labels ready: ${LABELS[*]}"
