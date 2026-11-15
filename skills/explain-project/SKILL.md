---
name: explain-project
description: >-
  Explain the current project to a developer colleague who has never seen it. Report only; a
  document only when the owner asks. Triggers: "explain project", "esittele projekti".
---
# Explain Project

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

Chat output, plain language per OWNER-CHAT, max ~35 lines:
- what it is and for whom
- the parts and what each does (one line each)
- the path of one request as a line of arrows, e.g. `client → api → db → reply`
- the data model
- privacy and security
- operations: deploy, checks, backups
- how it is developed
- what is next and known limits (open work-log TODOs, plan files)
- summary, always last: 2–3 short plain sentences — what the project is in one breath and the single most important thing to remember

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
