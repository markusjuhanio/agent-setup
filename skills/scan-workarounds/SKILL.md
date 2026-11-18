---
name: scan-workarounds
description: >-
  Scan existing code for workarounds: one need served by several patched-together parts, or custom
  code where a standard tool would do. Report only, no fixes. Triggers: "scan workarounds", "purkka".
---
# Scan Workarounds

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (may be its own git repo → `git -C`). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs/conventions: `$PROJ/docs/ki/`; reports: `$SCRATCH/reports/`.

Read-only scan of existing code (recent changes are `verify-changes`' job). Find each place where one need is served by several patched-together parts, or by custom code a standard tool or library would do. For each: the need, the parts today (file:line), the simpler way — checked against vendor docs, or marked unverified — and a recommendation: keep or simplify.

Also flag:
- Stale reasons: a documented reason is not a reason to keep. For each custom part, ask whether the need itself could be met by a simpler standard design (a standard daemon instead of a custom job) and whether the documented reason still holds today.
- Server tools: tools installed on the server outside the repo (e.g. log2ram) are in scope. If repo code exists only to compensate for such a tool, name removing or reconfiguring the tool as the simpler alternative; "external to the repo" is not a reason to keep.
- Leaky boundaries: a function whose interface is shaped by an old caller (argument parsing, printing, exit codes) instead of by its job; same-named files in two layers.
- Hidden errors: inherited behavior that swallows failures (an ignored exit code, a dropped error) is a finding, even if kept on purpose for parity.

Write the full report to `$SCRATCH/reports/workarounds-<slug>.md`, plain language per OWNER-CHAT. Chat gets only a short summary plus the report link. Open items the owner wants done are recorded in `$PROJ/docs/plans/roadmap.md` (the work order), not only in the report.
