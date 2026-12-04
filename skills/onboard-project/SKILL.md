---
name: onboard-project
description: >-
  Give a guided tour of the current project to a developer colleague who has never
  seen it, one chapter per message. Triggers: "onboard me", "perehdytä".
---

# Onboard Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then the code — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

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

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
