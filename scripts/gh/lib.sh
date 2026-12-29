#!/usr/bin/env bash
# ticketloop gh 脚本公共库：目标仓库探测（去组织化，spec C3）。
# resolve_repo [args...]（调用方整组 "$@" 传入）：
#   首参 = "-R owner/repo" / "--repo owner/repo" → 直接采用，SHIFTED=2（调用方 shift $SHIFTED 消费）
#   无参或首参非 flag（如 issue 号）→ 从 git remote get-url origin 探测，SHIFTED=0
# 失败一律 stderr + exit 1（不静默回退）。

resolve_repo() {
  SHIFTED=0
  case "${1:-}" in
    -R|--repo)
      REPO_FULL="${2-}"
      case "$REPO_FULL" in
        */*) : ;;
        *) echo "ERROR: -R 需 owner/repo 形式，收到: '$REPO_FULL'" >&2; exit 1 ;;
      esac
      SHIFTED=2
      return 0 ;;
    "") : ;;
    *) : ;;   # 非 flag 首参（如 issue 号）→ 不消费，SHIFTED=0
  esac
  local url u
  url=$(git remote get-url origin 2>/dev/null) || {
    echo "ERROR: 无法确定目标仓库（未传 -R owner/repo 且当前目录无 origin remote）" >&2
    exit 1
  }
  case "$url" in
    git@*:*) u="${url#git@*:}" ;;
    *) u="${url#*://}"; u="${u#*/}" ;;
  esac
  REPO_FULL="${u%.git}"
  case "$REPO_FULL" in
    */*) : ;;
    *) echo "ERROR: 无法从 remote 解析 owner/name: $url" >&2; exit 1 ;;
  esac
}
