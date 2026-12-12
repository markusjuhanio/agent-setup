---
name: scan-quality
description: >-
  Read-only scan of the project for existing bugs, reliability risks, fragmented logic,
  tangled code or config, brittle workarounds, test gaps, and design decisions with
  concrete maintenance harm.
---

# Scan Quality

Paths: per `~/agent-setup/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Ground rules (read first)

- Read-only: never change files, never run commands on the server. If a finding needs server output, write the exact command for the owner under Evidence ("Not confirmed").
- Read the KI index and the relevant domain modules (`$PROJ/docs/ki/<domain>/README.md` and the modules for the area you scan) before flagging anything; a design the KIs describe as intentional is not a finding unless you show concrete harm.
- **Noise filter (strict):** Do NOT report a finding unless it represents a concrete, plausible risk: incorrect behavior, outage, data loss or corruption, config drift, operational failure, a violation of the structural "boring code" rules (`~/agent-setup/rules/AGENTS.md` CODE-STYLE), or another maintenance hazard with a real cost in this setup. Missing optional improvements, cosmetic formatting/naming preferences, or theoretical best practices without a realistic failure or maintenance cost are NOT findings — drop them completely.
- **Low/Info restraint:** Do not create `Low` or `Info` items for cosmetic issues, minor cleanup, documentation gaps, or subjective design taste. Omit any severity section (including `Low` and `Informational Notes`) that has 0 items.
- Scope boundary: vulnerabilities, hardcoded secrets, exploit paths, and attacker-caused impact belong to `scan-vulnerabilities`. Do not analyze exploitability or security severity here. If one is obvious while scanning, add only a one-line entry under `Security Referrals`: file:line + why it needs `scan-vulnerabilities`; no attack details and no severity.
- Skip every step below that has no matching files in the repo, and do not mention skipped steps in the report.
- Never quote a secret value in the report or chat: give file:line and the variable name, value masked.
- The checklists below are prompts, not requirements. Do not report a generic item as a finding just because it is missing; report it only with concrete harm in this setup.
- Flag fragmented code or config only when splitting definitions, rules, constants, or logic across separate files or domains creates a real drift or bug risk and is not intentionally separated by the KIs.
- Flag tangled code or config when control flow breaks linear top-to-bottom execution (missing upfront guard clauses, nesting deeper than 2 levels, convoluted branches, circular dependencies, or dense chains) and a concrete simplification restores direct flow without breaking intentional boundaries.
- Flag unnecessary abstractions and hidden behavior: helper functions or classes extracted for single-use logic without a clear, standalone responsibility, deep inheritance, unnecessary wrapper layers, hidden side effects, implicit global state, or "magic" that hides data flow or error handling — ignore intentional boundaries documented in the KIs.
- Flag brittle workarounds / hacks ("purkka") only when an ad-hoc glue solution creates failure or maintenance risk and can be replaced cleanly with a native feature or proper abstraction — ignore intentional workarounds documented in the KIs.
- Flag dead code — unused functions, unreachable branches, stale config keys, obsolete scripts — only when it creates concrete maintenance risk, such as misleading reuse, drift, or hiding the real path; ignore harmless leftovers.

## Procedure

1. **Discover Project Components**:
  - Scan the domains in `$PROJ/docs/ki/README.md` and the project root.
  - Identify code entry points, services, infrastructure config, deployment scripts, scheduled jobs, tests, and shared helpers.
  - Note which components are present for targeted scanning.

2. **Scan for Existing Bugs**:
  - Null/undefined reference errors, unhandled exceptions, incorrect error propagation, wrong conditional logic, incorrect parsing, off-by-one behavior, and wrong state transitions.
  - Resource leaks (unclosed file handles, sockets, connections) or unbounded memory growth.
  - Race conditions in concurrent code, startup ordering, retries, or file/system state changes.
  - Missing validation only when it causes incorrect behavior, corruption, crash, or outage in this setup — not as a security finding.

3. **Scan Reliability and Failure Handling**:
  - Partial failure modes that leave inconsistent state, skip needed cleanup, or continue after a required step failed.
  - Missing readiness, health, or dependency ordering only where the absence causes a realistic startup or runtime failure.
  - Retries, timeouts, and fallback paths that can loop forever, hide the real failure, or make outage recovery harder.
  - Backup, restore, migration, or data maintenance logic present in the repo: check for concrete data loss or corruption risks.

4. **Scan Fragmented Definitions and Logic**:
  - Constants, ports, paths, schemas, rules, or behavior split across files or domains where part is defined in one place and part in another, creating a concrete drift or outage risk.
  - Duplicated validation, parsing, or helper logic across scripts and services that will break if updated in one place.
  - Ignore splits that are intentionally separated by privilege/isolation boundaries or KIs.

5. **Scan Tangled Code or Config**:
  - Non-linear control flow, missing upfront guard clauses, nesting deeper than 2 levels, or tangled fallback/retry paths that obscure execution or error handling.
  - Circular or tangled cross-module/cross-config dependencies that make state transitions error-prone.
  - Oversized or mixed-responsibility files only when the concrete structure already hides bugs or makes safe change unusually hard.
  - Only flag when a concrete simplification restores linear control flow or reduces risk without flattening intentional boundaries.

6. **Scan Brittle Workarounds and Ad-hoc Hacks**:
  - Arbitrary `sleep` delays used to paper over race conditions or startup ordering instead of proper readiness/health checks or service ordering.
  - Fragile string/regex/line-splitting parsing of structured data (JSON, CLI tables, config files) where native parsers or structured flags exist.
  - Re-implementing built-in capabilities of the underlying tool/service via external wrapper scripts, cron jobs, or text-munging patches.
  - Unnecessary pass-through wrappers or multi-hop glue scripts that add indirection without operational value.
  - Only flag when there is a cleaner, standard way to achieve the exact same behavior and the current hack is not documented as intentional in the KIs.

7. **Scan Design Decisions with Concrete Harm**:
  - Unnecessary abstractions: helper functions or classes extracted for single-use logic without a clear, standalone responsibility, deep inheritance, or unnecessary wrapper layers.
  - Lack of explicitness: hidden side effects, implicit global state, or "magic" where data flow or error handling cannot be read directly in place.
  - Wrong abstraction boundaries, tight coupling, or unclear ownership that has already caused or is likely to cause bugs or drift.
  - A component doing work another component already owns, when the duplication creates real maintenance cost.
  - Dead code — unused functions, unreachable branches, stale config keys, obsolete scripts — only when it creates real maintenance risk.
  - Technology or format misuse that makes normal operation harder than the standard alternative.
  - Do not report cosmetic taste, naming preference, or an intentional design documented in the KIs.

8. **Scan Deployment and Automation Reliability**:
  - Deployment scripts (`deploy.ts` / `deploy.sh`) and automation: missing pre-apply validation, unsafe partial-apply failure modes, unnoticed command failure, fragile host/path assumptions, or steps that can leave services half-configured.
  - Shell scripts: unquoted variables in dangerous filesystem contexts, insecure temp files, or missed failures when failures are not handled explicitly.
  - This step covers reliability and correctness only; attacker-controlled input and credential exposure belong to `scan-vulnerabilities`.

9. **Scan Test and Verification Gaps**:
  - Critical behavior with no practical verification path only when a failure would be hard to detect before users or data are affected.
  - Tests that cannot catch the behavior they claim to cover, or fixtures that no longer match the producer's real format.
  - Do not report generic "add more tests" items.

10. **Verify Findings**:
  - For each potential finding, re-read the relevant configuration files or code.
  - Check for mitigating factors that weren't initially considered:
    - Error handling or validation elsewhere in the call chain
    - Overriding configuration in included files or service drops
    - Defaults of the software that already provide the behavior
    - Intentional design documented in the KIs
    - Existing tests or operational checks that catch the failure
  - Consult documentation or search the web if uncertain about a finding's validity or default behavior.
  - **Discard** findings that are false positives, already mitigated, intentional per KIs, or purely theoretical/cosmetic.
  - Adjust severity down if existing controls reduce real-world impact.
  - For actionable findings, verify where possible:
    - Test configuration syntax only against the repo file using documented local checks.
    - Verify that proposed remediation would not break intended functionality.

11. **Generate Quality Report**:
  - Create markdown file `$SCRATCH/reports/quality-scan-findings.md` (create the folder if missing; git-ignored; never commit it).
  - Omit any severity section (`Critical Findings`, `High Severity Findings`, `Medium Severity Findings`, `Low Severity Findings`, `Informational Notes`) that has 0 items. Omit `Security Referrals` when empty.
  - Structure report as:

    ```markdown
    # Quality Scan Report

    ## Summary
    - Components scanned: <list of components>
    - Total findings: <number>
    - Critical: <number> | High: <number> | Medium: <number> | Low: <number> | Info: <number>

    ## Critical Findings
    ### <Finding Title>
    - **Component**: <code/infra/config/deploy/tests/automation>
    - **File**: <file path>
    - **Severity**: Critical
    - **Type**: <bug/reliability/fragmentation/tangled logic/workaround/design/dead code/test gap>
    - **Description**: <detailed explanation>
    - **Risk**: <concrete impact and how it can happen>
    - **Evidence**: <Confirmed: file:line and what it shows | Not confirmed: what is missing plus the exact owner command>
    - **Remediation**: <minimal, simple fix steps - keep it concise>
    - **Code Reference**: <ref_snippet>

    ## High Severity Findings
    <same format as above>

    ## Medium Severity Findings
    <same format as above>

    ## Low Severity Findings
    <same format as above>

    ## Informational Notes
    ### <Note Title>
    - **Component**: <component>
    - **File**: <file path>
    - **Description**: <concrete operational caveat or unverified boundary>
    - **Suggestion**: <optional action>

    ## Security Referrals
    - <file:line> — <one-line reason this needs scan-vulnerabilities; no attack details>

    ## Controls Confirmed
    - <control read this session> — <file:line> (facts only, one line each, no praise; omit the section if empty)
    ```

12. **Review the Report**:
  - Before output, review the report independently per `~/agent-setup/delegate.md` SUBAGENT-REVIEW: spawn `full-review` (`Model: pro`, never `fast-review`) in the background (Role `scan round N`; show progress via `update_focus`).
  - Give it the round number, the report path, output path `$SCRATCH/reports/quality-scan-review.md`, and this check: each finding's cited file:line must support its Evidence, Code Reference and severity per `~/agent-setup/skills/scan-quality/SKILL.md` (its Noise filter, Low/Info restraint, Severity Guidelines); a claim that fails or a finding the filter rejects → finding with file:line + minimal fix (fix or drop the entry); "Controls Confirmed" must hold at their file:line; what it cannot confirm → Unverified + the confirming command. It returns one line `Scan review #N: <findings by severity>`.
  - Resolve each finding; later rounds resume the same subagent with the round number + updated report path until a clean round.

13. **Severity Guidelines**:
  - **Critical**: Existing bug or design failure causing data loss/corruption, destructive behavior, or a core service outage with a realistic path.
  - **High**: Serious bugs, reliability risks, or design coupling likely to break core behavior or make recovery hard.
  - **Medium**: Concrete bugs causing incorrect behavior, config drift, race conditions, brittle workarounds with realistic failure risk, test gaps around critical behavior, or structural "boring code" violations that obscure error handling, state changes, or core control flow (nesting > 2, hidden side effects, implicit global state, magic).
  - **Low**: Concrete, low-likelihood issues, minor functional/config bugs, or isolated structural "boring code" and maintenance hazards with a clear cleanup path (such as an isolated single-use helper wrapper or missing upfront guard) — never cosmetic formatting or subjective naming nitpicks.
  - **Info**: Only high-signal operational notes needed to interpret scan coverage (e.g., server-side state not in repo); never generic best-practice advice.

14. **Output Confirmation**:
  - Report number of findings by severity.
  - Provide path to findings file.
  - Report review rounds + result; link the review report per LINKS.
  - Highlight most critical issues (or confirm none found).
  - End with the handoff line: "To fix findings: new session: plan fixes from <report path>."

## Notes

- If no actionable bugs or quality risks are found, still generate a report stating "No actionable bugs or quality risks found". A short or empty-findings report is the ideal result on a healthy repo: never pad it with generic checklist items to look thorough.
- Findings the owner defers to later are recorded in the work order, not only in the report.
