# ticketloop

Issue-driven AI pairing loop: from one GitHub issue through **brainstorm → spec → plan → TDD implementation → double review → PR → close & retro**, with the human deciding only at three checkpoints.

Comes with a **LESSONS ledger** (evidence counting → graduates into machine checks) and a **deterministic guard list** (code over model judgment where determinism is possible).

## Install (three steps)

1. Install upstream skill plugins (hard dependency for the Claude Code form; optional otherwise): `claude plugin install superpowers` and `claude plugin install mattpocock-skills`.
2. Install ticketloop: `claude plugin install ticketloop` (marketplace) or install this repo from a local path.
3. For other agent tools (Codex / Cursor / Gemini CLI / opencode): run `bash /path/to/ticketloop/init.sh` inside your target project — it preflights git/gh/auth, creates flow labels, writes the `ticketloop/` manual directory, and appends a snippet to your AGENTS.md. Claude Code users can skip this step.

## Quick start

- Claude Code: say `/ticketloop <issue>` (or "start #12" — auto-trigger is an optional enhancement).
- Other tools: say "start #12"; the agent reads `ticketloop/WORKFLOW.md` and executes stage by stage.

You are interrupted exactly three times (CP1 spec / CP2 plan / CP3 pre-merge), each time with one compact brief. Everything else runs autonomously, task by task: red → green → commit → push.

## Forms

- **A (Claude Code plugin)**: hard dependency on upstream skills — missing skill fails loud, never silently degrades.
- **B (AGENTS.md, tool-agnostic)**: manual is self-sufficient — every stage ships inline behavior (input / steps / output / failure handling); upstream skills are accelerators, not requirements.

## Requirements

Bash + Git + gh CLI (authenticated). `init.sh` on Windows requires WSL or Git Bash.

## Docs

Full documentation is in Chinese: see [README.md](README.md). Comparison with spec-kit / BMAD / superpowers: [docs/comparison.md](docs/comparison.md). FAQ: [docs/faq.md](docs/faq.md).

## License

MIT. The workflow was distilled from [tokenhub](https://github.com/unclemate/tokenhub) (reference implementation); execution skeleton builds on [obra/superpowers](https://github.com/obra/superpowers) and [mattpocock-skills](https://github.com/mattpocock/mattpocock-skills) (both MIT).
