# P2 扩展：多子项目仓配套协调（v1 未交付，占位）

多 repo 单体（monorepo-of-repos）项目——如主仓为纯文档、backend/console/tests 为平铺的独立 git repo——跨子项目的同一个 feature 需要配套协调：

- **同名 feature 分支**：每个涉及的子项目 checkout 同名分支（`feature/issue-NN-<slug>`），单据 issue 对齐配套关系。
- **worktree 就近**：worktree 建在各子项目仓内（`<subrepo>/.worktrees/<feature>`），不是父目录。
- **配套 PR**：每个涉及的仓各自建 PR，PR body `## 配套关系` 段双向互注配套 PR 号与单据 issue；完成判据 = 每个涉及的仓都建了 PR（逐仓 `gh pr list --head <feature>` 各出一条）。
- **并发隔离**：不同子项目可并行，同一子项目串行优先。

完整方法论见 tokenhub 主仓 `WORKFLOW.md`（reference implementation）。v1 单仓版不包含本扩展；需要时按上述四条手工执行。
