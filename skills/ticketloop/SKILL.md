---
name: ticketloop
description: 单据驱动的 AI 结对开发循环。当用户说"开始 #N"、"走 issue#N 的流程"、指派新 GitHub issue，或要求按规范流程处理单据（brainstorm → spec → plan → TDD 实现 → 双道 review → PR → 关单复盘）时使用。完整手册在插件 content/WORKFLOW.md，含确定性防护清单与 LESSONS 教训账本。
---

# ticketloop 循环执行

用户要处理 GitHub issue。执行规则与 `/ticketloop` command 完全一致：

1. 读插件手册 `${CLAUDE_PLUGIN_ROOT}/content/WORKFLOW.md`，从阶段 1 开始按序执行。
2. 先通读 `${CLAUDE_PLUGIN_ROOT}/content/guardlist.md` 与项目 `ticketloop/project.yml`（无则按模板缺省并提示补跑 init.sh）。
3. CP1/CP2/CP3 停下呈 brief（`${CLAUDE_PLUGIN_ROOT}/content/brief-templates/`）等拍板；其余阶段自主推进。
4. `[skill: ...]` 标注处依赖 superpowers / mattpocock-skills——A 形态缺失即 fail loud 升级，禁静默回退；B 形态（无上游 skill 环境）按手册内联行为执行。
5. 踩坑入册 `ticketloop/LESSONS.md`（规则 `${CLAUDE_PLUGIN_ROOT}/content/lessons-rules.md`）。
