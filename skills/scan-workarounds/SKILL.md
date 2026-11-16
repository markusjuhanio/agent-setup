---
name: scan-workarounds
description: >-
  Scan existing code for workarounds: one need served by several patched-together parts, or custom
  code where a standard tool would do. Report only, no fixes. Triggers: "scan workarounds", "purkka".
---
# Scan Workarounds

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (may be its own git repo → `git -C`). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs/conventions: `$PROJ/docs/ki/`; reports: `$SCRATCH/reports/`.

Read-only scan of existing code (recent changes are `verify-changes`' job). Find each place where one need is served by several patched-together parts, or by custom code a standard tool or library would do. For each: the need, the parts today (file:line), the simpler way — checked against vendor docs, or marked unverified — and a recommendation: keep or simplify.

Write the full report to `$SCRATCH/reports/workarounds-<slug>.md`, plain language per OWNER-CHAT. Chat gets only a short summary plus the report link.
