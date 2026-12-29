#!/usr/bin/env bash
# ticketloop init — 往目标项目落 B 形态（手册 + 脚本 + AGENTS.md 片段 + project.yml）
# 用法: 在目标项目根目录执行 bash /path/to/ticketloop/init.sh [--repo owner/repo] [--skip-wizard] [--force]
# 契约: preflight 先于任何写盘；重跑幂等（AGENTS.md 片段标记去重、project.yml 已存在不覆盖）；
#       落盘布局 <target>/ticketloop/ 单目录。
set -euo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_FLAG=""; SKIP_WIZARD=0; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO_FLAG="$2"; shift 2 ;;
    --skip-wizard) SKIP_WIZARD=1; shift ;;
    --force) FORCE=1; shift ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

# 1. preflight（先于任何写盘，fail loud）
command -v git >/dev/null || { echo "ERROR: git 未安装" >&2; exit 1; }
command -v gh >/dev/null || { echo "ERROR: gh CLI 未安装" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "ERROR: gh 鉴权无效——先 gh auth login 再跑 init" >&2; exit 1; }

TARGET=$(pwd)

# 2. label 预检（幂等创建须经确认；repo 未知则 WARN 跳过不阻塞）
REPO_FULL="$REPO_FLAG"
if [ -z "$REPO_FULL" ]; then
  REPO_FULL=$(cd "$TARGET" && git remote get-url origin 2>/dev/null | {
    read -r url
    case "$url" in
      git@*:*) u="${url#git@*:}" ;;
      *) u="${url#*://}"; u="${u#*/}" ;;
    esac
    echo "${u%.git}"
  } || true)
fi
if [ -n "$REPO_FULL" ]; then
  HAVE=$(gh label list -R "$REPO_FULL" --limit 100 2>/dev/null || true)
  MISSING=""
  for l in todo in-progress done; do
    grep -qx "$l" <<<"$HAVE" || MISSING="$MISSING $l"
  done
  if [ -n "$MISSING" ]; then
    if [ "$SKIP_WIZARD" -eq 1 ]; then
      echo "WARN: 缺 label:$MISSING（--skip-wizard 跳过创建，阶段 2/11 前请补）"
    else
      echo "缺 label:$MISSING"
      printf '用 labels-setup.sh 幂等创建? [y/N] '
      read -r ans || ans=""
      case "$ans" in
        y|Y) ( cd "$TARGET" && "$SRC/scripts/gh/labels-setup.sh" -R "$REPO_FULL" ) ;;
        *) echo "跳过创建——阶段 2/11 可能失败" ;;
      esac
    fi
  fi
else
  echo "WARN: 无法确定目标仓库（无 origin remote）——跳过 label 预检"
fi

# 3. 落盘 <target>/ticketloop/（project.yml 已存在不覆盖，--force 才覆盖）
mkdir -p "$TARGET/ticketloop/brief-templates" "$TARGET/ticketloop/scripts/gh"
for f in WORKFLOW.md guardlist.md lessons-rules.md LESSONS.md agents-snippet.md appendix-examples.md; do
  cp "$SRC/content/$f" "$TARGET/ticketloop/$f"
done
cp "$SRC/content/brief-templates/"*.md "$TARGET/ticketloop/brief-templates/"
cp "$SRC/scripts/gh/"*.sh "$TARGET/ticketloop/scripts/gh/"
chmod +x "$TARGET/ticketloop/scripts/gh/"*.sh
if [ -f "$TARGET/ticketloop/project.yml" ] && [ "$FORCE" -ne 1 ]; then
  echo "ticketloop/project.yml 已存在，跳过（--force 覆盖）"
else
  cp "$SRC/content/project.yml" "$TARGET/ticketloop/project.yml"
fi

# 4. AGENTS.md 片段（标记包裹，幂等追加）
if [ ! -f "$TARGET/AGENTS.md" ] || ! grep -q 'ticketloop:start' "$TARGET/AGENTS.md"; then
  { echo ""; cat "$SRC/content/agents-snippet.md"; } >> "$TARGET/AGENTS.md"
fi

# 5. 配置向导（逐问 build/test 命令，回车取模板缺省；写回 ticketloop/project.yml）
if [ "$SKIP_WIZARD" -eq 0 ]; then
  printf 'build_cmd [回车保留模板缺省]: '
  read -r v || v=""
  if [ -n "$v" ]; then sed -i "s|^build_cmd: .*|build_cmd: \"$v\"|" "$TARGET/ticketloop/project.yml"; fi
  printf 'test_cmd（{filter} 占位符可用）[回车保留模板缺省]: '
  read -r v || v=""
  if [ -n "$v" ]; then sed -i "s|^test_cmd: .*|test_cmd: \"$v\"|" "$TARGET/ticketloop/project.yml"; fi
fi

echo "ticketloop 已就绪：$TARGET/ticketloop/"
echo "下一步：对 agent 说\"开始 #N\"或用 /ticketloop <N> 启动单据循环。"
