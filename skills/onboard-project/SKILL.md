---
name: onboard-project
description: >-
  Give a guided tour of the current project to a non-technical newcomer who
  will maintain and further develop it, one chapter per message. Triggers:
  "onboard me", "perehdytä".
---

# Onboard Project

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. KIs/conventions: `$PROJ/docs/ki/`; owner docs: location per `$PROJ/docs/ki/conventions.md` → Owner docs; reports: `$SCRATCH/reports/`.

Read `$PROJ/docs/ki/` and the owner docs first, then inspect the actual source files and configs — describe only what those files and the code say; not found → "unknown". Docs and code disagree → describe what the code does and name the mismatch. Never show secrets or identifiers (`conventions.md` → Secrets): use placeholders like `<api-key>`.

Audience (default): assume the reader is not a technical specialist and will both maintain (keep the system running, monitor, troubleshoot) and further develop (change, extend, guide work on) the project. Switch to developer-level code depth only if the user asks for it.

Language: Match the trigger language. If triggered with `"perehdytä"` (or in Finnish), write the entire tour in Finnish, keeping code identifiers and file paths as-is and explaining technical terms in plain Finnish on first use.

Teaching style:
- **Simple, plain language:** Use short sentences, common words, and active voice. Avoid unexplained jargon. Unlike normal status chat (`OWNER-CHAT`), short everyday analogies are encouraged here when they make an abstract technical idea clear. Always connect each analogy directly to what the code actually does.
- **Step by step from the basics:** Assume no prior knowledge of protocols, file formats, databases, or code patterns. When a technical term or concept appears for the first time, explain what it is and why the project uses it in one or two simple sentences.
- **Contrast parallel paths:** Whenever the project has two or more ways to do a similar job (such as different network protocols, entry paths, request formats, storage layers, or modes), explain side by side how they differ in practice: what travels over each path, how each wraps or handles data, and why both exist.
- **Real names with plain meaning:** Always verify details in the actual source and config files instead of relying only on summary docs. Include real file paths and key module or function names so the reader can locate them in the repo, and explain what each name means in plain words right next to it.

## Guided tour — "onboard me", "perehdytä" (optional scope `: <area>`)

A guided tour instead of one overview — paced for a newcomer who will maintain and further develop the project.

1. **First message (Table of Contents):** Show a short numbered list of 5–8 chapters picked from the project's docs and code. Candidate topics:
   - what the project does and who uses it
   - the main parts and how they work together
   - how a request or data moves through the system (including parallel paths and how they differ)
   - what data the project stores and how it is structured
   - entry points and external connections (how users, commands, or other systems connect to it)
   - running and maintaining it (deploy, checks, logs, backups, common failures)
   - changing and developing it (local workflow, tests, safe places to extend, where to start reading)

   A scope after `:` (e.g., `onboard me: auth` or `perehdytä: api`) keeps every chapter inside that area and goes deeper there. Ask the user to confirm or adjust the plan (or ask for more technical depth if wanted) before starting Chapter 1.

2. **One chapter per message:** Inspect the actual source and config files for every chapter — never rely only on high-level summary docs. Keep each chapter focused and easy to read in one message (max ~75 lines), using this structure:
   - **Header:** `## Chapter X/N: <Title>` (or `## Luku X/N: <Otsikko>` in Finnish).
   - **What it is** — one or two plain sentences on what this part does and why the project needs it.
   - **How it works** — step-by-step walkthrough from start to finish in plain words (e.g., `user → entry point → core logic → storage → reply`). Explain unfamiliar concepts from the basics, use a short everyday analogy when helpful, contrast parallel paths or mechanisms side by side, and attach real module or function names in plain context.
   - **Connections & entry points** — how users, settings, commands, or external services reach this part, explained in plain words (skip only if purely internal).
   - **Example** — one concrete end-to-end trace grounded in the code: what enters, how each step changes it in plain words, and what the result is.
   - **Maintaining & extending** — what can fail and how to check it, what depends on what, and where to start when changing or adding behavior.
   - **Key files** — the 2–4 files to open first, as paths with one plain line on what each file does.
   - **Limits** — what this part does not cover, known weak points, or caveats found in the code.
   - **Prompt to continue:** End each chapter with `"Questions, or next?"` (or `"Kysymyksiä, vai jatketaanko seuraavaan?"` in Finnish).

3. **Interactive pacing:** Answer all follow-up questions in the same plain, code-verified style before moving to the next chapter. Describe only what the docs and code say; no secrets or identifiers.
4. **Missing KI docs:** If `$PROJ/docs/ki/` is missing or empty, build the tour directly from the code and owner docs, and state this briefly in the first message.
5. **Wrap-up:** After the final chapter, offer a short quiz/recall round using the `test-me` skill.

Document only on owner request: write `$SCRATCH/reports/explain-<slug>.md` and link it per LINKS.
