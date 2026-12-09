---
name: explain-project
description: >-
  Explain the current project or a specific subsystem to the owner in one
  clear overview. Report only. Triggers: "explain project", "esittele projekti".
---
# Explain Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

Language: Match the trigger language (if triggered in Finnish, write the explanation in Finnish following the `finnish-lang` skill while keeping code identifiers, file paths, and technical terms in English).

## Mode 1: Full Overview — "explain project", "esittele projekti"

Chat output, plain language per OWNER-CHAT, max ~40 lines:
- what it is and for whom
- the parts and what each does (one line each)
- public entry points (the main functions, routes, or commands meant to be called externally)
- the path of one request as a line of arrows, e.g. `client → api → db → reply`
- the data model
- privacy and security
- operations: deploy, checks, backups
- how it is developed
- what is next and known limits (open work-log TODOs, active plan files)
- summary, always last: 2–3 short plain sentences — what the project is in one breath and the single most important thing to remember

## Mode 2: Subsystem Deep Dive — "explain project: <area>", "esittele projekti: <osa-alue>"

When a specific module, layer, or folder is named:
- list the files in that area and the single responsibility of each
- trace the exact data flow (`input → validation/guards → state/DB changes → output`)
- list what it depends on and what calls it
- flag any subtle coupling, edge cases, or gotchas to keep in mind when building on top of it

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
