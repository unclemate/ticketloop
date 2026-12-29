# 确定性防护清单（单仓版）

确定性逻辑用代码/命令，不用模型判断。执行流程前通读本表；每条标注所属阶段与机械检查。

| # | 陷阱 | 防护 | 阶段 + 机械检查 |
|---|---|---|---|
| 1 | detached HEAD 丢 commit | worktree 建完立即建同名 feature 分支 | 7 · `git branch --show-current` 非空即通过 |
| 2 | 分支被切回 main 后误 commit | commit 前校验当前分支，被切回即 fail loud + reflog 定位 + 升级 | 7 · `git rev-parse --abbrev-ref HEAD` = `feature/*` |
| 3 | worktree 删丢未 push commit | commit 后必 push（P3），不等收尾 | 7 · 每次 commit 后紧跟 `git push`，非零即停 |
| 4 | 预存基线失败被误判本次引入 | 改动前存基线快照，改动后同 scope diff；CP3 brief 用 diff 填测试状态 | 7/CP3 · `.baseline-failures.txt` 存在于改动前 |
| 5 | 测试在主 checkout 误跑（污染/误判） | 测试一律在 worktree 内跑（cd 进去或等价机制） | 7 · 测试命令的 cwd = worktree 根 |
| 6 | gh issue 状态/label 操作静默失败 | 脚本 `set -euo pipefail`，非零退出即升级 | 2/11 · `issue-start.sh`/`issue-close.sh` 退出码 |
| 7 | 多任务并发互踩 worktree | 并发约束检查：worktree 非空时同项目串行优先（闭环判据 = push + PR 建） | 1 · `ls <repo>/.worktrees/` |
| 8 | 建单未经批准（outward-facing） | follow-up 建单前人类逐条批准，agent 不自主 `gh issue create` | 10.5 · 无机械检查，流程门 |
| 9 | 合并哨兵误判提前收尾 | 双确认：state=MERGED（取 mergeCommit.oid）+ 内容 diff 为空；squash/rebase 下禁用 merge-base 祖先判定 | 10/11 · `git diff <feature> <oid> --stat` 空 |
| 10 | 单文件回滚连带冲掉同文件其他未提交改动 | 回滚单文件前先 `git diff --stat <file>` 清点；回滚后复核为空 + `git show --stat` 核对在不在本次 commit | 7/9 · 回滚前后各一次 diff --stat |
| 11 | PR body 缺硬性段 | 建完 PR 即跑配套段校验，缺则补了再跑，非零不进合并等待 | 10 · `pr-body-check.sh <N>` 退出码 |

> 毕业条目从 `LESSONS.md` 迁入时追加编号；tokenhub 实战来源的 6 条惯例参考见 `appendix-examples.md`。
