# ticketloop

单据驱动的 AI 结对开发循环：从一个 GitHub issue 出发，走完 **brainstorm → spec → plan → TDD 实现 → 双道 review → PR → 关单复盘** 的完整闭环，人类只在三个 checkpoint 拍板，其余阶段 agent 自主推进。

配套 **LESSONS 教训账本**（证据计数 → 毕业成机器检查）与**确定性防护清单**（该用代码的不用模型判断），让流程随实战越用越硬。

## 为什么是 ticketloop

对照现有方案，ticketloop 补的是"流程的进化机制"：

| 能力 | spec-kit | BMAD | superpowers | ticketloop |
|---|---|---|---|---|
| spec/plan 拆解 | ✅ | ✅ | ✅ | ✅ |
| Checkpoint 一次拍板（late brief） | — | — | 部分 | ✅ CP1/CP2/CP3 |
| 教训账本（Seen 计数→毕业成机器检查） | — | — | — | ✅ |
| 确定性防护清单（代码守卫非模型判断） | — | — | 部分 | ✅ |
| 手册自足（无特定生态也能跑） | ✅ | ✅ | — | ✅ B 形态 |

## 安装（三步）

1. **装上游 skill 插件**（A 形态硬依赖；B 形态可选）：

   ```
   claude plugin install superpowers        # obra/superpowers
   claude plugin install mattpocock-skills  # mattpocock-skills
   ```

2. **装 ticketloop**：`claude plugin install ticketloop`（marketplace）或本地路径安装本仓。
3. **项目初始化（B 形态/其他 agent 工具）**：在目标项目根目录跑

   ```
   bash /path/to/ticketloop/init.sh
   ```

   会做 preflight（git/gh/鉴权）、label 预检创建、落盘 `ticketloop/`（手册+脚本+配置模板）、向 AGENTS.md 追加流程片段。**A 形态（Claude Code）可跳过本步直接用**，插件自带手册。

   init.sh 参数：`--repo owner/repo`（覆盖 remote 探测）、`--skip-wizard`（非交互：跳过 build/test 问答与 label 创建确认，缺 label 仅 WARN）、`--force`（覆盖已存在文件——缺省重跑绝不覆盖，保护你对手册与 LESSONS 账本的本地修改）。

## 快速开始

- Claude Code：对 agent 说 `/ticketloop <issue编号>`，或自然语言"开始 #12"（skill 自动匹配，可选增强）。
- 其他工具（Codex/Cursor/Gemini CLI/opencode 等）：init 后对 agent 说"开始 #12"——agent 读 `ticketloop/WORKFLOW.md` 按阶段执行。

流程中你只会被打断三次：CP1（spec 定稿）、CP2（plan 定稿）、CP3（合并前），每次一份浓缩 brief 逐项拍板；其余时间 agent 自主干活，逐 task 红→绿→提交→push。

## 双形态对照

| | A 形态（Claude Code 插件） | B 形态（AGENTS.md 通用） |
|---|---|---|
| 入口 | `/ticketloop N` 主入口；"开始 #N"自动触发为增强 | "开始 #N"，agent 读手册执行 |
| 上游 skill | 硬依赖（缺即 fail loud） | 可选增强（手册自足，缺了照跑） |
| 交付物 | 插件（本仓即发布根） | `init.sh` 落盘的 `ticketloop/` 目录 + AGENTS.md 片段 |
| 合并哨兵 | `/loop dynamic` 轮询或 `pr-watch.sh` | 人工通知"已合并，收尾" |

## 手册结构

```
ticketloop/
├── WORKFLOW.md          # 11 阶段循环（每阶段含输入/步骤/产出/失败处理四要素）
├── guardlist.md         # 确定性防护清单（执行前通读）
├── LESSONS.md           # 教训账本（骨架）
├── lessons-rules.md     # 入册/Seen 计数/毕业规则
├── brief-templates/     # CP1/CP2/CP3/异常升级 brief 模板
├── project.yml          # 项目配置（build/test 命令等，agent 阅读）
└── scripts/gh/          # 状态流转脚本（issue-start/close、pr-body-check、pr-watch…）
```

脚本统一从 `git remote get-url origin` 探测目标仓库，`-R owner/repo` 可覆盖；除 Bash/Git/gh 外零依赖。

## 平台要求

- Bash + Git + gh CLI（gh 需已鉴权：`gh auth status`）
- init.sh 在 **Windows 需 WSL 或 Git Bash**
- Claude Code 插件形态：另需上游 skill 插件（见安装第 1 步）

## License

MIT。致谢：流程方法论提炼自 [tokenhub](https://github.com/unclemate/tokenhub)（reference implementation）；部分执行骨架基于 [obra/superpowers](https://github.com/obra/superpowers) 与 [mattpocock-skills](https://github.com/mattpocock/mattpocock-skills)（均为 MIT）。
