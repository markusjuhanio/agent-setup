# TODO-project Knowledge Base (KI)

## Governance & Workflow

- System instructions & prompt rules: `~/agent-workflow/rules/AGENTS.md` (loaded by the `agent-workflow` plugin)
- Development workflow & protocols: `~/agent-workflow/workflow.md`
- Global conventions and project facts: [`conventions.md`](conventions.md)
- Work state log: [`../work-log.md`](../work-log.md)
- Owner docs (synced by `update-docs`): see [`conventions.md`](conventions.md) → Owner docs — the location is in the code repo, not in this folder

## Knowledge Domains

RULE: the KI tree mirrors the code tree. Each code domain gets its own folder `docs/ki/<domain>/` (README index + numbered modules), created and kept in sync by the `sync-kis` skill.

- **TODO domain name** (`TODO-code-folder/` → `docs/ki/TODO-domain/`): Active | Planned
  - TODO: one or two lines on what the domain does.
