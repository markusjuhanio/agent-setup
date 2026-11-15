---
name: explain-project
description: >-
  Explain the current project to a developer colleague who has never seen it: one overview,
  or a guided tour one chapter per message. Report only; a document only when the owner asks.
  Triggers: "explain project", "esittele projekti", "onboard me", "perehdätä".
---
# Explain Project

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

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

## Guided tour — "onboard me", "perehdätä" (optional scope `: <area>`)

A guided tour instead of one overview — paced for someone new to the project.

1. First message: a short table of contents — 5–8 chapters picked from the project's docs and code. Candidate topics: what it is, the parts, the path of one request, the data model, operations (deploy, checks, backups), how it is developed, where to start reading the code. A scope after ":" (e.g. `onboard me: dns`) keeps every chapter inside that area and goes deeper there.
2. Then one chapter per message: its title, max ~20 lines, plain language per OWNER-CHAT, one concrete example. End each chapter with "Questions, or next?"
3. Answer questions before moving on. Describe only what the docs and code say; no secrets or identifiers.
4. The project has no KI docs (`$PROJ/docs/ki/` missing or empty): build the tour from the code and the owner docs, and say so in the first message.
5. After the last chapter, offer a test-me round (the `test-me` skill).

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
