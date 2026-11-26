---
name: explain-project
description: >-
  Explain the current project to a developer colleague who has never seen it: one overview,
  a guided tour one chapter per message, or a feature list generated from the work order.
  Report only, except the feature list, which is written to a file.
  Triggers: "explain project", "esittele projekti", "onboard me", "perehdytä",
  "explain project features", "features", "ominaisuudet", "ominaisuuslista".
---
# Explain Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Mode: the request names features ("features", "ominaisuudet", "ominaisuuslista") → Feature list, even when it starts with "explain project"; "onboard me"/"perehdytä" → Guided tour; otherwise → Overview.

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

## Guided tour — "onboard me", "perehdytä" (optional scope `: <area>`)

A guided tour instead of one overview — paced for someone new to the project.

1. First message: a short table of contents — 5–8 chapters picked from the project's docs and code; every chapter follows the same parts (what it is, how it works, key files, example, limits). Candidate topics: what it is, the parts, the path of one request, the data model, operations (deploy, checks, backups), how it is developed, where to start reading the code. A scope after ":" (e.g. `onboard me: dns`) keeps every chapter inside that area and goes deeper there.
2. Then one chapter per message: its title, max ~40 lines, plain language per OWNER-CHAT, the same labelled parts in every chapter — skip a part only when the project has nothing for it:
   - What it is — one or two sentences.
   - How it works — the path step by step, e.g. `client → api → db → reply`.
   - Key files — the 2–4 files a reader should open first, as paths.
   - Example — one concrete case end to end.
   - Limits — what it does not cover, known weak points.
   End each chapter with "Questions, or next?"
3. Answer questions before moving on. Describe only what the docs and code say; no secrets or identifiers.
4. The project has no KI docs (`$PROJ/docs/ki/` missing or empty): build the tour from the code and the owner docs, and say so in the first message.
5. After the last chapter, offer a test-me round (the `test-me` skill).

## Feature list — "explain project features", "features", "ominaisuudet", "ominaisuuslista" (optional scope `: <area>`)

Writes `$PROJ/docs/product/features.md`, a generated view of the work order; the work order stays the only source (no work-order file → the decision docs and the work log are the sources, step 1).

1. Sources: the work order (location per `$PROJ/docs/ki/conventions.md` → Work order — a file such as `docs/plans/roadmap.md`) and `$PROJ/docs/plans/decisions/`. No work-order file (Work order `none`, an external tracker, or the named file missing) → build the list from the decision docs and the work log (`$PROJ/docs/work-log.md` + `$PROJ/docs/work-log-archive/`) instead, and say so in the first line.
2. Areas: pick 5–8 from the project (e.g. protection, privacy, management, stats and reports, infrastructure). When the file exists, keep its areas so versions stay comparable; a new area only for features that fit none. A scope after ":" (e.g. `features: privacy`) regenerates only that area; the other areas stay as they are.
3. User-visible capabilities only; internal refactors and server upkeep that no user notices are left out. Each feature one line in plain English for a non-technical reader, with a status:
   - Done: the work order marks it done and the code has it, or the code and owner docs show it running today (even when the work order lists it as an idea or something to test); done in the work order but not found in the code → Unclear.
   - Planned: a work-order item or an approved decision.
   - Idea to validate: listed as an idea or something to test; parked items (kept "so nothing is lost") count here, not as Planned.
4. No internal names, file paths, secrets or identifiers. Do not invent features; a source that is unclear → leave the feature out and list it at the end under "Unclear" with one line on why.
5. First line: "Generated from the work order; do not edit by hand, regenerate after work-order changes." No work-order file → "Generated from the decision docs and the work log (no work-order file); do not edit by hand, regenerate after changes." Format: one `## <area>` heading per area, one `- <feature> — <status>` line per feature, `## Unclear` last.
6. Show the diff, then propose a commit message.

Document in the other modes only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
