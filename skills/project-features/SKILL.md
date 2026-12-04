---
name: project-features
description: >-
  Generate the project's user-visible feature list from the work order, decision
  docs, work log, code and docs. Writes $PROJ/docs/product/features.md. Triggers:
  "explain project features", "features", "ominaisuudet", "ominaisuuslista".
---

# Project Features

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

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
