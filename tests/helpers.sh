#!/usr/bin/env bash
# 测试公共件：mock gh（PATH shim，状态读 $GH_MOCK_STATE，动作写 $GH_MOCK_LOG）+ 断言
# 依赖边界：纯 bash，零第三方依赖。

PASS=0
fail() { echo "FAIL: $*" >&2; exit 1; }

assert_eq() { # actual expected [label]
  [ "$1" = "$2" ] || fail "${3:-assert_eq}: got '$1' want '$2'"
  PASS=$((PASS + 1)); echo "ok: ${3:-eq}"
}

assert_contains() { # haystack needle [label]
  case "$1" in *"$2"*) PASS=$((PASS + 1)); echo "ok: ${3:-contains}" ;; *) fail "${3:-contains}: '$2' not found" ;; esac
}

assert_not_contains() { # haystack needle [label]
  case "$1" in *"$2"*) fail "${3:-not_contains}: '$2' unexpectedly found" ;; *) PASS=$((PASS + 1)); echo "ok: ${3:-not_contains}" ;; esac
}

assert_fail() { # cmd... → 期望非零退出
  if "$@" >/dev/null 2>&1; then fail "assert_fail: command succeeded: $*"; fi
  PASS=$((PASS + 1)); echo "ok: fails-as-expected: $1"
}

make_mock_gh() { # <bin-dir>
  local bin="$1"; mkdir -p "$bin"
  cat > "$bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -u
[ -n "${GH_MOCK_LOG:-}" ] && [ -n "${GH_MOCK_STATE:-}" ] || { echo "mock gh: GH_MOCK_LOG/GH_MOCK_STATE required" >&2; exit 9; }
printf '%s\n' "$*" >> "$GH_MOCK_LOG"
sub="$1"; shift
case "$sub" in
  auth) exit "${GH_MOCK_AUTH_FAIL:-0}" ;;
  label)
    case "${1:-}" in
      create) exit 0 ;;
      list) [ -n "${GH_MOCK_LABEL_LIST_FAIL:-}" ] && { echo "mock gh: label list simulated failure" >&2; exit 1; }
            [ -f "$GH_MOCK_STATE/labels" ] && cat "$GH_MOCK_STATE/labels" || true ;;
      *) exit 1 ;;
    esac ;;
  issue)
    case "${1:-}" in
      view)
        num=""; mode=""
        while [ $# -gt 0 ]; do
          case "$1" in
            -R) shift 2 ;;
            --json) mode="$2"; shift 2 ;;
            -q) shift 2 ;;
            [0-9]*) num="$1"; shift ;;
            *) shift ;;
          esac
        done
        case "$mode" in
          state) [ -f "$GH_MOCK_STATE/issue-$num-state" ] && cat "$GH_MOCK_STATE/issue-$num-state" || echo OPEN ;;
          *) echo "mock gh: unsupported view mode" >&2; exit 1 ;;
        esac ;;
      edit)
        if [ -f "$GH_MOCK_STATE/edit-fail-once" ]; then rm -f "$GH_MOCK_STATE/edit-fail-once"; exit 1; fi
        exit 0 ;;
      *) exit 0 ;;
    esac ;;
  pr)
    case "${1:-}" in
      view)
        [ -n "${GH_MOCK_PR_VIEW_FAIL:-}" ] && { echo "mock gh: pr view simulated failure" >&2; exit 1; }
        num=""; mode=""
        while [ $# -gt 0 ]; do
          case "$1" in
            -R) shift 2 ;;
            --json) mode="$2"; shift 2 ;;
            -q) shift 2 ;;
            [0-9]*) num="$1"; shift ;;
            *) shift ;;
          esac
        done
        case "$mode" in
          state) [ -f "$GH_MOCK_STATE/pr-$num-state" ] && cat "$GH_MOCK_STATE/pr-$num-state" || echo OPEN ;;
          body) [ -f "$GH_MOCK_STATE/pr-$num-body" ] && cat "$GH_MOCK_STATE/pr-$num-body" || { echo "mock gh: no body fixture" >&2; exit 1; } ;;
          *) echo "mock gh: unsupported pr view mode" >&2; exit 1 ;;
        esac ;;
      *) exit 0 ;;
    esac ;;
  *) echo "mock gh: unsupported subcommand: $sub" >&2; exit 1 ;;
esac
MOCK
  chmod +x "$bin/gh"
}
