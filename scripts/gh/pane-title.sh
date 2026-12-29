#!/usr/bin/env bash
# pane-title — claude 所在标签页标题语义化设置/复位（阶段 1 / 阶段 11 共用，可选模块）
# 用法: pane-title.sh set "issue#NN <slug>" | reset
# 行为: tmux 反查 claude 祖先 PID → window_id 精准定位（rename 跟 claude 进程走而非跟焦点走）；
#       无 tmux 环境提示人工处理；失败吞掉不阻塞（UX 增强，非 fail-loud）
set -euo pipefail
ACTION="${1:?用法: pane-title.sh set <title> | reset}"
TITLE="${2:-}"

if [ -n "${TMUX:-}" ]; then
  ancestor=$(pid=$$; for i in $(seq 1 20); do [ "$pid" = 1 ] && break; echo "$pid"; pid=$(ps -o ppid= -p "$pid" | tr -d ' ') || break; [ -z "$pid" ] && break; done | paste -sd'|' -)
  claude_win=$(tmux list-panes -a -F '#{pane_pid} #{window_id}' | awk -v re="^($ancestor) " 'match($0,re){print $2; exit}' || true)
  if [ -n "$claude_win" ]; then
    tmux rename-window -t "$claude_win" "$TITLE" || true
    if [ "$ACTION" = "reset" ]; then
      pane_id=$(tmux display-message -t "$claude_win" -p '#{pane_id}' || true)
      mkdir -p "$HOME/.claude/.pane-states" || true
      printf 'done' > "$HOME/.claude/.pane-states/$pane_id" 2>/dev/null || true
    fi
  fi
else
  if [ "$ACTION" = "set" ]; then
    echo "[ticketloop] 无 tmux，请手动改标签页为: $TITLE"
  else
    echo "[ticketloop] 无 tmux，标签页无需复位"
  fi
fi
