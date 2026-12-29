---
description: 启动 ticketloop 单据驱动开发循环——对 GitHub issue #N 执行 11 阶段流程（brainstorm → spec → plan → TDD 实现 → 双道 review → PR → 关单复盘）
allowed-tools: Bash, Read, Write, Edit, Grep, Glob, Agent, Skill
---

# ticketloop：单据循环入口

用户给出 GitHub issue 编号 $ARGUMENTS（或从上下文取当前单据编号）。按以下步骤执行：

1. **读手册**：完整流程以 `${CLAUDE_PLUGIN_ROOT}/content/WORKFLOW.md` 为准——从阶段 1（理解/brainstorm）按序执行到阶段 11（关单/清理），阶段内含确定性条件子步骤（3.5/6/7.5），触发条件满足才跑。
2. **先读防护**：执行前通读 `${CLAUDE_PLUGIN_ROOT}/content/guardlist.md`（确定性防护清单）与项目根 `ticketloop/project.yml`（本项目 build/test 命令与配置；若项目还没跑 init.sh 生成配置，按模板缺省执行并提示用户补跑）。
3. **推进规则**：CP1/CP2/CP3 三个 checkpoint 停下呈 brief（模板在 `${CLAUDE_PLUGIN_ROOT}/content/brief-templates/`）等人类拍板；阶段 10.5 建单等人类批准；其余阶段自主推进，逐 task 完成不打断。
4. **硬依赖（fail loud）**：本插件 A 形态依赖 superpowers 与 mattpocock-skills 的部分 skill（手册以 `[skill: ...]` 标注）。目标会话技能暴露集中找不到所需 skill 时，**立即呈异常 brief 升级人类，禁止静默回退或自制等价实现**。
5. **教训账本**：过程踩坑按 `${CLAUDE_PLUGIN_ROOT}/content/lessons-rules.md` 格式记候选，随文档 PR 提交。

现在从手册阶段 1 开始执行 issue $ARGUMENTS。
