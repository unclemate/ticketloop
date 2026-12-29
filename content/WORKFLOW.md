# Workflow: 单据驱动开发循环（ticketloop）

**形态**：会话级操作手册。在装了 ticketloop 的项目里，对 agent 说 `/ticketloop <N>`（Claude Code 主入口）或"走 issue#N 的流程"，即按本手册执行。无 orchestrator/webhook（KISS/YAGNI），执行器 = 当前会话（人 + agent）。

**双形态依赖说明**：
- **A 形态（Claude Code 插件）**：硬依赖 obra/superpowers 与 mattpocock-skills 中的部分 skill——手册标注 `[skill: xxx]` 处，skill 未暴露即 fail loud 呈异常 brief，禁静默回退。
- **B 形态（AGENTS.md 通用）**：本手册自足——`[skill: xxx]` 处均内联了等价行为描述，无上游 skill 照常执行；装了则调用获得增强。

**文档结构**：本手册 = 词汇 + 阶段序列（每阶段含执行四要素：输入/步骤/产出/失败处理）。文末附录 = P 铁律 + 命令速查 + 异常场景 + 性能惯例。配套文件：`<ticketloop>/brief-templates/`（CP brief 模板）、`<ticketloop>/guardlist.md`（确定性防护清单，执行前通读）、`<ticketloop>/lessons-rules.md` + `<ticketloop>/LESSONS.md`（教训账本）、`<ticketloop>/project.yml`（项目配置，仅 agent 阅读不解析）、`<ticketloop>/scripts/gh/`（状态流转脚本）。

**路径约定**：`<ticketloop>` 指流程资产根——**A 形态 = 插件根**（`${CLAUDE_PLUGIN_ROOT}`），**B 形态 = 项目内 `ticketloop/` 目录**（init.sh 落盘处）。手册中所有脚本与模板路径均相对该根调用；裸写 `scripts/gh/...` 在两种形态下都不可执行。

## 词汇

- **Trigger**：当前仓库 GitHub issue 的新建/指派/reopen（reopen = done label 移除）。审查打回不算新 trigger（循环内回环）。
- **Checkpoint**：CP1（spec）/CP2（plan）/CP3（合并前）呈 late brief（草稿+审+建议合一），人类一次拍板。ad-hoc checkpoint：并发检查、brainstorm 开放问题、task 异常。
- **Push right**：涉及人类前做最多工作，brief 给链接不给 raw。

## 触发条件

当前仓库出现新 issue（新建/指派/reopen）。主入口 `/ticketloop <N>`；自然语言"开始 #N"在 A 形态下由 skill 描述自动匹配（可选增强，非必成能力）。

## 执行者与人类边界

- **审查模型**：spec/plan/whole-branch 审查建议用强模型；project.yml `review_model` 可配置，缺省沿用会话当前模型，允许人工选档。
- 每任务 review = agent 跑 code-review，对 F/I finding 自主裁决并修；无法自主裁决的致命项升级人类。
- 合并 = 人类在 GitHub 界面按（必须走 PR，不直推 main）。
- 关单 + worktree 清理 = 人类合并后 agent 自动接手。

---

## 阶段序列

### 阶段 1：理解 / brainstorm

- 读单据（`gh issue view <N> --json title,body,labels`）+ 相关代码（有结构化索引工具优先用索引，无则精准检索）。
- [skill: brainstorming] 定方案。B 内联：必须人类裁决的开放问题，当场一次问一个 + 附推荐；方案以选项表呈现（每项含取舍与推荐），定稿后再动工。
- 标签页语义化（可选模块，非阻塞）：`<ticketloop>/scripts/gh/pane-title.sh set "issue#NN <slug>"`（slug ≤12 字符语义浓缩，复用已有 spec 元数据头；无 tmux 时脚本提示人工手动改）。阶段 3 把 slug 落盘到 spec 元数据头。
- 文档/API 溯源类取证可后台委派并行；产出入仓后直接喂 spec §1；主会话只消费综合后的文件。
- **四要素**
  - 输入：issue 全文、相关代码与文档
  - 步骤：读单据 → 定位相关代码 → 开放问题逐个裁决 → 方案表定稿
  - 产出：方案草案 + 裁决记录（折进 spec §1/§2）
  - 失败处理：取证失败 → 缺口如实写入 spec §1；无法收敛方案 → ad-hoc checkpoint 升级

### 并发约束检查（阶段 1 内，确定性）

- 查 `<repo>/.worktrees/` 非空 → 当前任务与未清理任务隔离：同项目串行优先（一个闭环完成再开下一个，闭环判据 = commit 已 push + PR 已创建）；宁可串行，不冒 worktree 分支互踩（guardlist #7）。
- 所有单据走全量阶段序列，无轻量/全量分流。

### 阶段 2：更新单据状态（agent 自主）

- 跑 `<ticketloop>/scripts/gh/issue-start.sh <N>`（已关则 reopen + 加 `in-progress` 移 `done`；幂等）。
- label 首次使用前确认存在：init.sh 已预检创建；仍缺失 → `<ticketloop>/scripts/gh/labels-setup.sh` 补建后重跑。
- 幂等无破坏性，agent 自主跑；脚本非零退出（fail loud）才升级人类。
- **四要素**
  - 输入：issue 编号
  - 步骤：issue-start.sh → 确认输出 `in-progress`
  - 产出：issue 进入 in-progress 态
  - 失败处理：非零退出 → 按报错补 label 或升级人类

### 阶段 3：写 spec

- **建 worktree（前置，先于任何产物落盘）**：`<repo>/.worktrees/feature-issue-NN-<slug>`，建完**立即**在其内 `git checkout -b feature/issue-NN-<slug>`（防 detached HEAD 丢 commit，guardlist #1）。spec/plan/实现全在此 worktree 内进行，阶段 5 的 commit+push 才有分支可用。
- 路径 `docs/superpowers/specs/YYYY-MM-DD-issueNN-<slug>-design.md`（worktree 内）。
- 结构：元数据头（工作项/类型/严重程度/日期/slug/基线 commit）→ §1 背景与根因（取证表格化）→ §2 决策表（`# | 决策点 | 备选 | 裁决 | 理由`）→ §3 核心设计（决策表化，叙述只留"为什么选这个不选那个"，实现细节归 plan）。
- 阶段 1 生成的 slug 写入元数据头。
- **四要素**
  - 输入：阶段 1 方案草案与裁决记录
  - 步骤：落盘元数据头 → §1 取证表 → §2 决策表 → §3 设计
  - 产出：spec 文件
  - 失败处理：取证缺口 → 显式标注"未证实"禁拍脑袋；决策无胜者 → 命中阶段 3.5

### 阶段 3.5：grill 门控（条件子步骤，非默认）

- **触发条件**（确定性，全部未命中 → 跳过直接进阶段 4）：
  1. spec §2 存在 ≥2 个可行且互斥的方案且无胜者且无人类裁决记录；或
  2. 触碰计费/配额/鉴权/数据迁移等高危区；或
  3. 复用已有单据的方案（幽灵单风险——旧基线快照未复测）。
- 命中 → [skill: grilling] 对 spec 拷问（非对人）。B 内联：对 §2 决策表逐项质询"反方方案为何不成立"，每项找到反驳或改裁决，修订直接回写 spec 再进阶段 4。
- 会话内进行，无 subagent，成本近乎零。
- **四要素**
  - 输入：spec 初稿
  - 步骤：判触发 → 逐决策质询 → 回写
  - 产出：拷问后的 spec（降低 CP1 回环概率）
  - 失败处理：质询后仍无胜者 → 升级人类裁决

### 阶段 4：审 spec

- [skill: code-review 强审查模型] 派 subagent 对 spec + 相关代码跑审查，产出 F/I/M finding（F=致命打回级 / I=重要 / M=次要）。**输入切片**：spec 文件 + 精准代码片段（阶段 1 定位的符号）+ 审查边界声明（只审以上产出，禁全库扫描；漏判由阶段 9 whole-branch 兜底）。
- B 内联（无 subagent 工具）：主会话以 F/I/M 清单逐项自查 spec 决策表与代码锚点——每条决策问"代码证据支持吗"，结论记录后进 CP。
- 多轮直至无致命 F。
- **四要素**
  - 输入：spec + 精准代码片段
  - 步骤：派审查（或自查）→ F/I/M 逐条裁决采纳/驳回 → 修 spec
  - 产出：定稿 spec + 审结论（进 CP1 brief）
  - 失败处理：致命 F 修不动 → ad-hoc checkpoint 升级

### CP1：spec checkpoint

- 呈 brief（`<ticketloop>/brief-templates/cp1.md`），人类对每个 F/I/M finding 拍板"改 / 不改"。
- 打回 → 回环阶段 3（循环内回环，非新 trigger）。
- **handoff 落盘**：`docs/superpowers/handoffs/issueNN-cp1.md`（模型档位/已定稿文件清单/重载说明）。
- **上下文压缩**（正向通过后）：A 形态 `/clear`，重载 = 本手册 + 定稿 spec + project.yml + handoff；B 形态：写 handoff 文件，新会话读手册 + spec + handoff 续跑。打回不压缩（保留取证助重写）。

### 阶段 5：写 plan

- 路径 `docs/superpowers/plans/YYYY-MM-DD-issueNN-<slug>.md`，TDD task 列表 T1-Tn。
- 每 task 四段式契约：**Files**（Create/Modify 含行号锚点）/ **Interfaces**（签名/常量/migration 名）/ **要点**（3-5 条约束，含 LESSONS 陷阱引用）/ **验证**（测什么属性，不写测试代码草稿）。
- [skill: writing-plans]。B 内联：按上述契约直写。
- **commit + push**：spec/plan 写完后在 feature 分支 commit + push（P3——文档丢即重写，先推远端）。
- **LESSONS 候选随 PR 提交**：过程发现的坑按 `lessons-rules.md` 格式写候选（规则 + Why + 证据 + Seen 1），阶段 9 结束、阶段 10 push 前一并 commit；入库前须人类批准（CP3 一并拍板）；重复已有条目则 Seen +1 更新日期同批 commit。
- **四要素**
  - 输入：定稿 spec
  - 步骤：拆 T1-Tn（每 task 四段契约）→ commit + push
  - 产出：plan 文件
  - 失败处理：spec 决策无法落成 task → 回阶段 3 补决策

### 阶段 6：审 plan（条件子步骤）

- **跳过条件**（确定性，全部满足才跳）：plan ≤2 task 且无接口新增/签名变更/行为语义变更、无 migration、无跨仓配套。命中跳过 → CP2 简化为人类过目 task 列表（plan 近乎复述 spec，质量由阶段 4 审 spec + 阶段 8/9 在真实 diff 上兜底）。
- 未命中 → [skill: code-review] 审 plan 与 spec 一致性 / task 漏项 / TDD 顺序；输入切片同阶段 4（目标产出 = plan 文件 + spec 决策表）。
- B 内联：主会话对照 spec §2 逐决策核 plan task 覆盖，漏项回写。
- **四要素**
  - 输入：plan + spec 决策表
  - 步骤：判跳过 → 审（或自查）→ 修 plan
  - 产出：定稿 plan + 审结论（进 CP2 brief）
  - 失败处理：与 spec 矛盾 → 回阶段 5 改 plan 或回阶段 3 改 spec

### CP2：plan checkpoint

- 呈 brief（`<ticketloop>/brief-templates/cp2.md`；跳过阶段 6 时省去审结论项），人类拍板。
- 打回 → 回环阶段 5。
- handoff 落盘（`issueNN-cp2.md`）+ 上下文压缩同 CP1（A 形态 SDD 中途不 clear——保测试红绿/worktree 路径/分支防护史，CP3 前不 clear）。

### 阶段 7：实现

- **进入阶段 3 已建的 worktree 并复用**（不再新建；意外丢失则按 guardlist #1 重建同名分支，reflog 找回 commit）。
- **测试基线快照**（改动前）：范围 = plan Files 点名模块；跑 project.yml `test_cmd` + filter，**命中 0 必须 fail loud**（防假基线）；失败清单存 `<worktree>/.baseline-failures.txt`；**快照先于任何代码改动**（guardlist #4）。
- **执行**：[skill: implement] 主会话内联逐 task；task 触及 ≥5 文件时保留 subagent 隔离执行。B 内联：逐 task TDD——红（先写失败测试，watch it fail）→ 绿（最小实现）→ 重构 → 全绿自动进下一个，不每 task 停下问人。
- **分支防护**（guardlist #2/#3/#10）：
  - commit 前校验 `git rev-parse --abbrev-ref HEAD` = feature 分支；被切回 main → fail loud 停下，reflog 定位，呈异常 brief 升级；
  - commit 后必 push 到 remote（P3）；
  - commit 后 `git show --stat` 校验文件清单只含本 task Files 点名文件——多出无关文件/删除 = 树被污染，停手呈异常 brief，不 push。
- **测试验证分层**：默认跑与基线**同 filter 同 scope**，与基线 diff（同 scope 同 diff，防把范围外预存红误判为本次引入）；范围外回归由阶段 9 + 发布前全量兜底。**改动前后同命令同 scope、退出码语义明确、失败清单可提取**（test_cmd 契约五条见 project.yml 注释）。
- **四要素**
  - 输入：定稿 plan + worktree + 基线快照
  - 步骤：逐 task 红→绿→重构→commit→push
  - 产出：全部 task 完成、全绿、已 push 的 feature 分支
  - 失败处理：测试卡住/分支污染 → escalation brief（`<ticketloop>/brief-templates/escalation.md`）升级

### 阶段 7.5：e2e 用例开发与测试（条件子步骤）

- **触发条件**（确定性，全未命中 → 跳过）：spec 明确要求 e2e；或改动含新 API 端点 / 新 UI 交互路径 / 跨页流程。
- 用例位置随项目约定（如 `tests/` 目录），作为 plan task 纳入 T1-Tn，阶段 8/9 review 照常覆盖。
- e2e 随实现补齐并跑通；红 → 回阶段 7 修实现或修用例，**不允许跳过失败用例交差**。
- 真机/真环境验证（如 spec 要求）：结果如实进 CP3 brief item，未跑诚实标注 Not run。
- **四要素**
  - 输入：spec e2e 要求 + 实现分支
  - 步骤：写用例 → 跑通（红 → 修）→ 真机（可选）
  - 产出：全绿 e2e + 真机结论
  - 失败处理：环境起不来 → escalation 升级，不静默跳过

### 阶段 8：每任务 review（逐 task 触发）

- 每完成一个 Tn，[skill: code-review] **Standards 单轴**（仅 standards，1 个 reviewer）对该 task diff；输入切片：task diff + 该 task Files 点名符号。
- agent 对 F/I finding 自主裁决并修；无法自主裁决的致命项 ad-hoc 升级（escalation brief）。
- B 内联：Standards 检查清单逐项核对——命名一致/边界完整/错误处理 fail loud/测试测真行为非 mock；F/I 记录并修。
- **四要素**
  - 输入：task diff
  - 步骤：单轴审 → 裁决 → 修 → 复跑该 task 测试
  - 产出：干净 task + 审结论
  - 失败处理：致命项 → escalation 升级

### 阶段 9：whole-branch review

- 全分支 [skill: code-review] **双轴**（Standards + Spec 并行；Spec 轴 = 代码是否符合单据 issue/spec 决策表）。
- **输入切片**：全分支 diff + 单据 + spec §2；精准片段 = 全 task Files 并集。
- **自检**：对比本单 finding 数与历史同类；若显著下降（如 >40%）说明切片过窄，放宽边界；阶段 8 单轴漏判 spec 偏差 → 回调阶段 8 双轴。
- 两道 review 结论合进 CP3 brief。
- B 内联：主会话先 Standards 轴逐项过全 diff，再 Spec 轴对照 spec §2 逐条核，两份结论分开记录。
- **四要素**
  - 输入：全分支 diff + spec
  - 步骤：双轴审 → 裁决 → 修 → 复跑全量相关测试
  - 产出：干净分支 + 两轴结论（进 CP3）
  - 失败处理：致命 F → 修后重审本轴

### CP3：合并前最终确认

- 呈 brief（`<ticketloop>/brief-templates/cp3.md`），人类拍板"可合并"。

### 阶段 10：push + PR（CP3 授权后 agent 自主）

- push feature 分支 + 建 PR（[skill: pr] 生成 body；B 内联：body 含硬性段落——TL;DR / 改动摘要 / 测试状态 / **`## 配套关系`**（单仓写"无配套方"也要有此段）/ 衍生 follow-up）。
- 建完即跑 `<ticketloop>/scripts/gh/pr-body-check.sh <N>`，缺「## 配套关系」段补了再跑，非零退出不进合并等待。
- **Loop A（合并哨兵）双形态**：
  - A 形态：`/loop dynamic` 每 20 分钟 `gh pr view <N> --json state` 探测（首次立即做一次，不等周期）；state=MERGED → 停止，接手阶段 11。或用 `<ticketloop>/scripts/gh/pr-watch.sh <N> [间隔秒]` 阻塞轮询。
  - B 形态：人工回会话通知"已合并，收尾"。
- 会话中断哨兵失联 → 人工兜底通知，接手阶段 11。
- **四要素**
  - 输入：CP3 授权 + 干净分支
  - 步骤：push → 建 PR → body 校验 → 挂哨兵
  - 产出：PR + 等待合并态
  - 失败处理：body 校验非零 → 补段重跑；push 被拒 → 异常场景 8

### 阶段 10.5：派生 follow-up 建单（CP3 延伸，人类批准门）

- CP3 brief 已列 follow-up 清单（每条：问题简述 / 类型 / 严重程度 / 描述骨架 / agent 建议）。
- **建单须人类逐条批准**（outward-facing），agent 不自主建单。
- 批准后 `gh issue create`（Bug 用 `bug`、需求用 `enhancement` label）；与主单据关单解耦，不阻塞收尾。
- 不重建主单据、不改主单据字段。

### 阶段 11：关单 + 清理（人类合并后 agent 自动接手）

- 触发 = Loop A 探测 state=MERGED，或人工通知"已合并，收尾" → agent 接手，自动：
  0. **先验后动**（防哨兵误判）：`gh pr view` 确认 state=MERGED（取 mergeCommit.oid）+ `git fetch origin --force` + `git diff <feature> <mergeCommit.oid> --stat` 为空。**禁用 merge-base**（squash/rebase 合并下恒假阴性，guardlist #9）。任一未过 → 视为未合并，回等待态呈异常 brief。
  1. **先跑结构化复盘**（[skill: retro]；B 内联三问：本单踩了什么新坑 / 已有条目哪些 Seen+1 / 哪些坑可机械化成防护），再生成关单摘要 = CP3 浓缩版（TL;DR + 改动摘要 + 合入 main 的 commit id + 衍生 follow-up）。**素材复用 retro 产出，不二次总结**。复盘若有模型档位回扫（哪些人类消息该升档），候选记入 project.yml 相邻 notes 或 follow-up。
  2. 验证分支 HEAD 已合入 main（同步骤 0 双确认），未过 fail loud 停下。
  3. 摘要写临时文件（如 `/tmp/summary-issue<N>.md`）。
  4. 跑 `<ticketloop>/scripts/gh/issue-close.sh <N> <摘要文件>`（回写评论 + close + `done` label；幂等）。
  5. worktree 清理 + 删基线快照 + 删临时摘要文件 + 标签页复位（`<ticketloop>/scripts/gh/pane-title.sh reset`，可选模块）。
  6. **教训入册核对**（`lessons-rules.md`）：候选已在阶段 5/9 随 PR commit（CP3 已拍板），此步仅核对——复盘若再暴露 PR 未覆盖的新坑，记入下一单据或补 PR；重复条目 Seen +1 更新日期同批 commit；Seen ≥3 在复盘时毕业进 guardlist。
- **四要素**
  - 输入：MERGED 确认 + CP3 brief + retro 产出
  - 步骤：双确认 → 复盘 → 摘要 → issue-close → 清理 → 入册核对
  - 产出：已关单据 + 干净工作区 + LESSONS 更新
  - 失败处理：双确认未过 → 回等待态呈异常 brief；close 脚本非零 → 升级

---

# 附录

## 一、不可协商原则层（P 铁律）

- **P1 worktree 就近**：worktree 建在 `<repo>/.worktrees/<feature>`，建完立即在其内建同名 feature 分支。单仓项目与上游工具默认一致，无覆盖需求。
- **P3 commit 先 push**：子仓/本仓 commit 后**必须立即 push 到 remote**——worktree 删除即丢未 push commit，push 是唯一的防丢线。逐 task 执行，不等收尾。
- **P5 两道 review 前置于合并请求**：**创建 PR / 请求合并前**必须完成两道 review（阶段 8 每任务 Standards 单轴 + 阶段 9 whole-branch 双轴）。逐 task push（P3）不违反本条——两道 review 把守的是"进 PR"这道门，不是"上远端"。
- **P2 同名分支配套**（多子项目仓协调，本 v1 不交付）：跨仓 feature 用同名 feature 分支 + 配套 PR，靠单据 issue 对齐。见 `extensions/multi-repo.md`。

## 二、命令速查（按阶段组织）

### 建 worktree + feature 分支（阶段 7）
```bash
git worktree add .worktrees/feature-issue-NN-<slug>
cd .worktrees/feature-issue-NN-<slug> && git checkout -b feature/issue-NN-<slug>
```

### commit + push（阶段 7，逐 task）
```bash
git rev-parse --abbrev-ref HEAD        # 校验 = feature 分支（guardlist #2）
git add <本 task Files 点名文件> && git commit -m "feat: ..."
git show --stat                        # 校验清单只含点名文件（guardlist #10）
git push -u origin HEAD:<feature>      # P3，commit 后必推
```

### PR 创建（阶段 10）
```bash
gh pr create --title "<标题 ≤70 字符>" --body-file <md>
<ticketloop>/scripts/gh/pr-body-check.sh <N>        # 缺「## 配套关系」段非零退出
```
body 硬性段落：TL;DR / 改动摘要 / 测试状态 / **`## 配套关系`**（单仓写"无配套方"）/ 衍生 follow-up。

### 合并后清理（阶段 11，双确认后才删）
```bash
gh pr view <N> --json state,mergeCommit          # state=MERGED，取 mergeCommit.oid
git fetch origin --force
git diff <feature> <mergeCommit.oid> --stat      # 为空才动手（guardlist #9）
git worktree remove .worktrees/<feature> && git worktree prune
rm -f .baseline-failures.txt /tmp/summary-issue<N>.md
```

### follow-up 建单（阶段 10.5，人类批准后）
```bash
gh issue create --title "[遗留] ..." --body-file <md> --label bug      # 或 --label enhancement
```

### 状态流转脚本（阶段 2/10/11）
| 脚本 | 用法 | 作用 |
|---|---|---|
| `issue-start.sh <N>` | 阶段 2 | reopen + in-progress（幂等） |
| `pr-body-check.sh <N>` | 阶段 10 | PR body 配套段校验 |
| `pr-watch.sh <N> [秒]` | 阶段 10 | 合并哨兵阻塞轮询 |
| `issue-close.sh <N> <摘要>` | 阶段 11 | 评论 + close + done（幂等） |
| `labels-setup.sh [label...]` | init/补建 | 幂等建 label（缺省 todo/in-progress/done） |
| `pane-title.sh set/reset` | 阶段 1/11 | 标签页标题（可选模块，fail-soft） |

均支持首参 `-R owner/repo` 覆盖（缺省从 `git remote get-url origin` 探测）。

## 三、异常场景

### 异常 1 — 脏状态残留
- 现象：`git status --short` 有未提交改动，建 worktree 前未清理。
- 规则（强制自检）：建 worktree 前必跑 `git status --short`；发现脏状态**停止**，先 stash/commit/清理，不带脏状态进 worktree。

### 异常 3 — PR review 反馈需修订
- 规则：回 worktree 改 → 重走 commit+push（P3）→ 同分支 push 自动更新 PR → 通知人类重新 review。**不重建 worktree、不改分支名**。

### 异常 4 — merge 冲突
- 本地 sync main 冲突：冲突解决是语言任务不脚本化，人工解决后 `git add . && git merge --continue`。
- PR 远端冲突（main 已变不可直接合）：回 worktree `git fetch origin main && git rebase origin/main`（或 merge）解决 → 重走 P3 push → PR 自动更新 → 通知重新 review。不重建 worktree、不改分支名。

### 异常 5 — 删 worktree 前未确认已合并
- 规则：清理前双确认（PR state=MERGED 取 mergeCommit.oid + 内容 diff 为空）任一未过 → **停止不删**，排查分支为何未合入（P3 未执行？PR 未合并？），修复后重跑验证。

### 异常 6 — 会话中断恢复
- 检测：重进 worktree 后 ①`git status --short` 查未提交 ②`git log --oneline -3` 看最近 commit ③`git rev-parse HEAD` vs `git rev-parse @{u}`（或 `git ls-remote origin <feature>`）比对是否已 push。
- 恢复：未提交 → 评估 commit 或 stash；未 push → 立即 `git push -u origin HEAD:<feature>`；确认齐后继续。
- 预防：逐 task commit+push（P3）缩短中断窗口。

### 异常 7 — worktree 建立中途失败
- 现象：worktree add 成功但后续（基线测试等）失败，留半成品。
- 规则：未 push 任何 commit，无丢失包袱——`git worktree list` 确认路径 → `git worktree remove` + `prune` → 排查原因重跑。

### 异常 8 — push 被远端拒绝
- 现象：push 报 non-fast-forward（远端被重写/被删/权限变更）。
- 规则：`git fetch origin <feature>` 比对 → 远端被重写时人工评估 rebase 后重推 → **不自动 `--force`**（force 覆盖他人工作，必须人类确认）→ 远端分支被删则重建 `git push -u origin HEAD:<feature>`。

### 异常 9 — gh 鉴权过期
- 处理：`gh auth login` 重新鉴权 → 重试原命令。预防：会话恢复后、到推送阶段前先 `gh auth status` 探测（init.sh 与异常 9 同源）。

## 四、性能与惯例附录

- **共享构建缓存**：worktree 内构建可复用主 checkout 的缓存目录（如 Rust 的 `CARGO_TARGET_DIR`、等价语言机制），产物按指纹隔离无正确性污染；代价是同目录并发构建串行与磁盘累积（定期清理）。
- **项目惯例教训**：语言/框架特有陷阱压缩版见 `<ticketloop>/appendix-examples.md`（源自 tokenhub 实战，惯例参考非通用防护）。
- **e2e 端口等环境参数**：进 `project.yml`（如 `e2e_port`），不硬编码进手册。
