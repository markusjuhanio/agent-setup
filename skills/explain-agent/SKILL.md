---
name: explain-agent
description: >-
  Explain this agent setup (`~/agent-workflow`) to someone who has never seen it. Report only; a
  document only when the owner asks. Triggers: "explain agent", "esittele agentti".
---

# Explain Agent

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

Read first: `~/agent-workflow/plugin.json`, `~/agent-workflow/hooks.json`, `~/agent-workflow/rules/AGENTS.md`, `~/agent-workflow/workflow.md`, `~/agent-workflow/planned-mode.md`, `~/agent-workflow/delegate.md`, `~/agent-workflow/handoff.md`, `~/agent-workflow/agents/`, `~/agent-workflow/skills/*/SKILL.md`, `~/agent-workflow/scripts/`, plugin link `~/.gemini/config/plugins/agent-workflow`, and `~/agent-workflow/agent-template/`. Describe only what those files say; not found → "unknown". Never show secrets or identifiers; use placeholders like `<org-id>`.

Language: Match the trigger language (if triggered in Finnish, write the explanation in plain, natural Finnish matching `~/agent-workflow/rules/AGENTS.md` CHAT, while keeping code identifiers, file paths, and technical terms in English).

Chat output, plain language per OWNER-CHAT, max ~35 lines:

- the problem it solves
- the parts and what each does (one line each)
- the life of a Planned task as a line of arrows; how Direct and Fast differ
- what the owner sees and decides
- the safety rails and what enforces each
- which model is used for what, per the files read — none states it → "unknown"
- known limits
- summary, always last: 2–3 short plain sentences — what the setup is in one breath and the single most important thing to remember

Document only on owner request: write `$SCRATCH/reports/explain-agent.md` and link it per LINKS.
