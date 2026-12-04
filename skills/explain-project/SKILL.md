---
name: explain-project
description: >-
  Explain the current project to a developer colleague who has never seen it in one
  overview. Report only. Triggers: "explain project", "esittele projekti".
---
# Explain Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

## Overview — "explain project", "esittele projekti"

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
