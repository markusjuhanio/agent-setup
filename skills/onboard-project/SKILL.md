---
name: onboard-project
description: >-
  Give a guided tour of the current project to a developer colleague who has never
  seen it, one chapter per message. Triggers: "onboard me", "perehdytä".
---

# Onboard Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then inspect the actual source code — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

Language: Match the trigger language. If triggered with `"perehdytä"` (or in Finnish), write the entire tour in Finnish following the `finnish-lang` skill, keeping code identifiers, file paths, and technical terms in English.

## Guided tour — "onboard me", "perehdytä" (optional scope `: <area>`)

A guided tour instead of one overview — paced for someone new to the project.

1. **First message (Table of Contents):** Show a short numbered list of 5–8 chapters picked from the project's docs and code. Candidate topics: overview & purpose, architecture & parts, request/data path, data model, public interfaces & entry points, operations (deploy, checks, backups), development & testing workflow, and where to start reading the code. A scope after `:` (e.g., `onboard me: auth` or `perehdytä: api`) keeps every chapter inside that area and goes deeper there. Ask the user to confirm or adjust the plan before starting Chapter 1.
2. **One chapter per message (Code-first depth):** Inspect the actual source files (`.ts`, `.sql`, config files, etc.) for every chapter — never rely solely on high-level summary docs. Show real function names, TypeScript types/interfaces, and concrete data structures. Format every chapter consistently (max ~60 lines, plain language per `OWNER-CHAT`):
   - **Header:** `## Chapter X/N: <Title>` (or `## Luku X/N: <Otsikko>` in Finnish).
   - **What it is** — one or two sentences.
   - **How it works** — the step-by-step code path with real function/module calls, e.g. `route → service() → db.query() → reply`.
   - **Public interface** — main exported functions, types, routes, or commands exposed by this layer (skip only if purely internal).
   - **Key files** — the 2–4 source files a reader should open first, as paths.
   - **Example** — one concrete end-to-end case showing actual input shape, processing, and output object/result.
   - **Limits** — what it does not cover, known weak points, or gotchas in the code.
   - **Prompt to continue:** End each chapter with `"Questions, or next?"` (or `"Kysymyksiä, vai jatketaanko seuraavaan?"` in Finnish).
3. **Interactive pacing:** Answer all follow-up questions thoroughly using code references before moving to the next chapter. Describe only what the docs and code say; no secrets or identifiers.
4. **Missing KI docs:** If `$PROJ/docs/ki/` is missing or empty, build the tour directly from the code and owner docs, and state this briefly in the first message.
5. **Wrap-up:** After the final chapter, offer a short quiz/recall round using the `test-me` skill.

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
