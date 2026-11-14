---
name: scan-workarounds
description: >-
  Scan existing code for workarounds: one need served by several patched-together parts, or custom
  code where a standard tool would do. Report only, no fixes. Triggers: "scan workarounds", "purkka".
---
# Scan Workarounds

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. In in-repo mode `$PROJ` is the code repo: do not run its git commands as a second repo. KIs/conventions: `$PROJ/docs/ki/`; reports: `$SCRATCH/reports/`.

Read-only scan of existing code (recent changes are `verify-changes`' job). Find each place where one need is served by several patched-together parts, or by custom code a standard tool or library would do. For each: the need, the parts today (file:line), the simpler way — checked against vendor docs, or marked unverified — and a recommendation: keep or simplify.

Write the full report to `$SCRATCH/reports/workarounds-<slug>.md`, plain language per OWNER-CHAT. Chat gets only a short summary plus the report link.
