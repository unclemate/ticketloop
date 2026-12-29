#!/usr/bin/env bash
# PR 合并哨兵：阻塞轮询指定 PR 状态，MERGED/CLOSED 即输出一行并退出（0）。
# 用法：pr-watch.sh [-R owner/repo] <pr号> [间隔秒=600]
# 供 Monitor/until 循环使用；每次 stdout 行 = 一次通知事件。
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
resolve_repo "$@"; shift "$SHIFTED"
num=${1:?用法: pr-watch.sh [-R owner/repo] <pr号> [间隔秒]}
interval=${2:-600}

state=""
while :; do
  state=$(gh pr view "$num" -R "$REPO_FULL" --json state -q .state 2>/dev/null) || {
    echo "ERROR: pr 查询失败（gh 未鉴权/网络/权限）——停止轮询，排查后重跑（见异常 9）" >&2
    exit 1
  }
  case "$state" in
    MERGED) echo "PR $REPO_FULL#$num merged"; exit 0 ;;
    CLOSED) echo "PR $REPO_FULL#$num closed without merge"; exit 0 ;;
    OPEN) : ;;
    *) echo "PR $REPO_FULL#$num unexpected state: $state" >&2; exit 1 ;;
  esac
  sleep "$interval"
done
