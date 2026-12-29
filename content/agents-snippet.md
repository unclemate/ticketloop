<!-- ticketloop:start -->
# ticketloop 单据驱动开发流程

本仓库采用 ticketloop 单据驱动开发循环。处理 GitHub issue 时：

1. **入口**：完整手册在 `ticketloop/WORKFLOW.md`——从阶段 1（理解/brainstorm）按序执行到阶段 11（关单/清理），阶段内含确定性条件子步骤（3.5/6/7.5）。
2. **触发**：用户说"开始 #N"或直接指派 issue 即启动；CP1/CP2/CP3 三个 checkpoint 停下呈 brief 等人类拍板，其余阶段自主推进。
3. **先读**：`ticketloop/guardlist.md`（确定性防护清单，执行前通读）与 `ticketloop/project.yml`（本项目 build/test 命令与配置）。
4. **教训账本**：踩坑入册 `ticketloop/LESSONS.md`（规则见 `ticketloop/lessons-rules.md`：证据计数，Seen ≥3 毕业成机器检查）。
5. **脚本**：状态流转用 `ticketloop/scripts/gh/`（issue-start / issue-close / pr-body-check / pr-watch / labels-setup / pane-title）。

上游 skill（obra/superpowers、mattpocock-skills）可用时按手册 `[skill: ...]` 标注调用获得增强；不可用时按手册内联行为执行（B 形态自足）。
<!-- ticketloop:end -->
