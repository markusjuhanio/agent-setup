---
name: explain-agent
description: >-
  Explain this agent setup (`~/agent-setup`) to someone who has never seen it. Report only; a
  document only when the owner asks. Triggers: "explain agent", "esittele agentti".
---
# Explain Agent

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. Reports: `$SCRATCH/reports/`.

Read first: `~/agent-setup/AGENTS.md`, `~/agent-setup/workflow.md`, every `~/agent-setup/skills/*/SKILL.md`, `~/agent-setup/scripts/`, the hook config (`~/.config/devin/config.json` → `hooks`; `.devin/hooks.v1.json` in the code repo when present) and `~/agent-setup/agent-template/`. Describe only what those files say; not found → "unknown". Never show secrets or identifiers; use placeholders like `<org-id>`.

Chat output, plain language per OWNER-CHAT, max ~35 lines:
- the problem it solves
- the parts and what each does (one line each)
- the life of a Planned task as a line of arrows; how Direct differs
- what the owner sees and decides
- the safety rails and what enforces each
- which model is used for what, per the files read — none states it → "unknown"
- known limits
- summary, always last: 2–3 short plain sentences — what the setup is in one breath and the single most important thing to remember

Document only on owner request: write `$SCRATCH/reports/explain-agent.md` and link it per LINKS.
