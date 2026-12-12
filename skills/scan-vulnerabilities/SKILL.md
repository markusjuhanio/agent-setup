---
name: scan-vulnerabilities
description: >-
  Read-only attacker-minded scan of the project for concrete vulnerabilities and attack
  paths: exposed entry points, authentication and authorization flaws, injection, secrets,
  unsafe cryptography, dependency risk, and broken privilege boundaries.
---

# Scan Vulnerabilities

Paths: per `~/agent-setup/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Ground rules (read first)

- Read-only: never change files, never run commands on the server, never run an exploit or active vulnerability scan. If a finding needs server output, write the exact command for the owner under Evidence ("Not confirmed").
- Read the KI index and the security module of each domain you scan (`$PROJ/docs/ki/<domain>/README.md`, `$PROJ/docs/ki/<domain>/03-security*.md`) before flagging anything; a setting the KIs describe as intentional is not a finding unless you show a concrete way to abuse it.
- Threat model: `$PROJ/docs/ki/conventions.md` → Threat model (who can reach the system and from where, what protects it, what is open on purpose). If it is still `TODO`, ask the owner for it before scanning; without a threat model, severities are guesses. A service that is not reachable from outside is not judged as if it were.
- Think like an attacker: start from what each attacker type can reach, then trace a complete path to impact. A missing control is a finding only when the path is realistic in this setup.
- **Noise filter (strict):** Do NOT report a finding unless it represents a concrete, plausible security risk: unauthorized access, privilege escalation, data or secret exposure, attacker-caused outage, or attacker-caused data corruption. Missing optional hardening, style preferences, or theoretical best practices without a realistic attack path in this setup are NOT findings — drop them completely.
- **Low/Info restraint:** Do not create `Low` or `Info` items for cosmetic issues, minor cleanup, documentation gaps, or missing hardening on internal/localhost-only components. Omit any severity section (including `Low` and `Informational Notes`) that has 0 items.
- Scope boundary: non-security bugs, reliability problems, and test gaps belong to `scan-quality`; structural bloat, fragile design, workarounds, and maintenance risks without a concrete attacker path belong to `scan-architecture`. Do not duplicate them here.
- Web application domains (API, frontend): scan them as a web application: login and sessions, privilege boundaries between the app user and anything it runs with higher rights, dependencies (audit output from the owner or a documented local audit command), HTTP headers and CORS. A domain marked Planned, or with no code in the repo, gets no findings.
- Skip every step below that has no matching files in the repo, and do not mention skipped steps in the report.
- Never quote a secret value in the report or chat (tokens, passwords, keys, anything under `$PROJ/docs/ki/conventions.md` → Secrets): give file:line and the variable name, value masked.
- The checklists below are prompts, not requirements. Do not report a generic item as a finding just because it is missing; report it only with a concrete attack path in this setup. Do not recommend obsolete options.

## Procedure

1. **Map the Attack Surface**:
  - Scan the domains in `$PROJ/docs/ki/README.md` and the repo layout.
  - Identify entry points: web routes, API endpoints, login/session code, admin interfaces, uploads, webhooks, background jobs that handle outside input, network listeners, infrastructure config, deployment scripts, and local tools that run with higher rights.
  - Identify trust boundaries: internet/internal network, unauthenticated/authenticated, user/admin, tenant boundaries, client/server, application/system user, and secret/non-secret data.
  - Identify attacker types from the threat model: outside attacker, authenticated low-rights user, malicious tenant or customer, attacker with local low rights, dependency/supply-chain attacker.

2. **Trace Attack Paths**:
  - For each important entry point, trace input from the attacker-controlled source to the sensitive action or data.
  - Follow the path across modules and config; do not stop at the first missing check.
  - Record the concrete impact only when the path is plausible: what the attacker can read, change, execute, or interrupt.
  - Drop paths blocked by a real control elsewhere in the chain.

3. **Scan Authentication and Sessions**:
  - Login bypasses, weak password or token storage, predictable reset/session tokens, missing expiry or rotation, session fixation, insecure cookie handling, and logout/revocation gaps.
  - CSRF only where a browser-facing state-changing endpoint has a concrete abuse path.
  - Rate limiting or lockout only where the threat model expects protection against online guessing.

4. **Scan Authorization and Privilege Boundaries**:
  - Missing server-side authorization checks, object-level access flaws, tenant isolation gaps, mass assignment, admin functions reachable by normal users, and privilege escalation through helper tools or services.
  - Boundaries where the application causes a higher-rights service, shell command, database user, or deployment mechanism to act on attacker-controlled input.

5. **Scan Injection and Unsafe Input Handling**:
  - SQL, shell command, template, LDAP, or code injection; path traversal; unsafe file upload or archive extraction; server-side request forgery; cross-site scripting; unsafe deserialization.
  - TypeScript/Node entry points: external programs must run through argv arrays with `shell: false` when input can affect the command; flag shell strings or concatenated command lines with attacker-controlled input.
  - Shell scripts: unquoted attacker-controlled variables in dangerous contexts, command injection, insecure temp files.
  - Validation is a finding only when missing validation creates a concrete attack path.

6. **Scan Secrets and Cryptography**:
  - Hardcoded passwords, API keys, tokens, private keys, tracked `.env` files with sensitive data, PEM/KEY files in the repo, secrets in logs, secrets in git history when available.
  - Secrets passed where they are exposed to other users or processes in this setup.
  - Weak cryptography in active use: obsolete hashes for passwords, insecure randomness for tokens, broken TLS versions or ciphers on exposed endpoints, missing certificate validation.
  - Never print the secret value; mask it.

7. **Scan Dependency and Supply-Chain Risk**:
  - Use audit output supplied by the owner or a dependency audit command documented in `$PROJ/docs/ki/conventions.md` → Local checks. Do not invent a command.
  - Check lock files for known risky packages only when the repo or KIs give enough information to identify the risk.
  - Flag unpinned or mutable dependency sources only when they create a concrete supply-chain risk in this project.

8. **Scan Network and Infrastructure Exposure**:
  - Firewall: world-open sensitive ports or admin interfaces not justified by the threat model; default ACCEPT where it exposes services.
  - SSH: root login, password authentication, unrestricted world access, or forwarding features only when they create a concrete attack path in this setup.
  - DNS: open resolver, exposed control endpoints, missing rate limits where abuse is realistic.
  - Web/TLS: exposed admin/debug endpoints, weak TLS on browser-facing endpoints, missing headers only where a concrete browser attack path exists.
  - Systemd/services: network-facing services running with unnecessary rights or missing isolation only where compromise has a realistic blast radius.

9. **Scan Deployment and Operational Security**:
  - Deployment scripts and privileged helpers: command injection, unvalidated paths, hardcoded credentials, unsafe secret handling, or partial-apply behavior that an attacker can turn into access or outage.
  - CI/CD or automation files present in the repo: exposed secrets, overly broad tokens, unsafe pull-request execution, or artifact signing/verification gaps only when concrete.

10. **Verify Findings**:
  - For each potential finding, re-read the relevant configuration files or code.
  - Check for mitigating factors that weren't initially considered:
    - System-level configurations not in the repo (e.g., files under `/etc` the repo does not manage)
    - Overriding configurations in systemd service drops or included config files
    - Default behaviors of the software that already enforce the safe setting
    - Related security measures (firewall, VPN, localhost binding, proxy authentication) that neutralize the risk
    - Validation, authorization, escaping, or error handling elsewhere in the call chain
  - Consult documentation or search the web if uncertain about a finding's validity or default behavior.
  - **Discard** findings that are false positives, already mitigated, intentional per KIs/threat model, or purely theoretical.
  - Adjust severity down if compensating controls reduce real-world impact.
  - For actionable findings, verify where possible without active attacks:
    - Test configuration syntax only against the repo file using documented local checks.
    - Check whether the finding is reachable in the operational context described by the threat model.
    - Verify that proposed remediation would not break intended functionality.

11. **Generate Vulnerability Report**:
  - Create markdown file `$SCRATCH/reports/vulnerability-scan-findings.md` (create the folder if missing; git-ignored; never commit it).
  - Omit any severity section (`Critical Findings`, `High Severity Findings`, `Medium Severity Findings`, `Low Severity Findings`, `Informational Notes`) that has 0 items.
  - Structure report as:

    ```markdown
    # Vulnerability Scan Report

    ## Summary
    - Components scanned: <list of components>
    - Total findings: <number>
    - Critical: <number> | High: <number> | Medium: <number> | Low: <number> | Info: <number>

    ## Critical Findings
    ### <Finding Title>
    - **Component**: <web/api/auth/infra/secrets/dependencies/deploy/code>
    - **File**: <file path>
    - **Severity**: Critical
    - **Type**: <exposure/authentication/authorization/injection/secret/crypto/dependency/privilege boundary/misconfiguration>
    - **Description**: <detailed explanation>
    - **Attack path**: <who can reach it, what they control, each step to impact>
    - **Risk**: <concrete impact>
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

    ## Controls Confirmed
    - <control read this session> — <file:line> (facts only, one line each, no praise; omit the section if empty)
    ```

12. **Review the Report**:
  - Before output, review the report independently per `~/agent-setup/delegate.md` SUBAGENT-REVIEW: spawn `full-review` (`Model: pro`, never `fast-review`) in the background (Role `scan round N`; show progress via `update_focus`).
  - Give it the round number, the report path, output path `$SCRATCH/reports/vulnerability-scan-review.md`, and this check: each finding's cited file:line must support its Evidence, Attack path, Code Reference and severity per `~/agent-setup/skills/scan-vulnerabilities/SKILL.md` (its Noise filter, Low/Info restraint, Severity Guidelines); a claim that fails or a finding the filter rejects → finding with file:line + minimal fix (fix or drop the entry); "Controls Confirmed" must hold at their file:line; what it cannot confirm → Unverified + the confirming command. It returns one line `Scan review #N: <findings by severity>`.
  - Resolve each finding; later rounds resume the same subagent with the round number + updated report path until a clean round.

13. **Severity Guidelines**:
  - **Critical**: Exploitable remote code execution, authentication bypass, world-open critical admin interfaces, hardcoded or leaked secrets with real access, disabled core security controls on exposed assets, or attacker-caused data loss/corruption.
  - **High**: Weak authentication/authorization, unnecessary network exposure of sensitive surfaces, broken trust or privilege boundaries, weak cryptography in active use, or a realistic path to significant data access.
  - **Medium**: Concrete misconfigurations with a realistic attack path, missing security logging where required by threat model/KIs, limited injection or exposure paths, or dependency risks with plausible impact.
  - **Low**: Only concrete, low-likelihood security issues with limited impact — never missing optional hardening on non-exposed services or subjective nitpicks.
  - **Info**: Only high-signal operational notes needed to interpret scan coverage (e.g., server-side state not in repo); never generic best-practice advice.

14. **Output Confirmation**:
    - Keep the chat message compact per `~/agent-setup/workflow.md` OWNER-CHAT. Full details, code snippets, `file:line` lists, and evidence stay in the `.md` report file.
    - Report the finding counts by severity (or confirm none found).
    - Link the report file with a clickable `file://` path per LINKS.
    - Report review rounds and result, with a clickable `file://` link to the review report per LINKS.
    - Highlight the top findings (and any non-trivial finding) in plain, everyday language without jargon (omit if none found):
      - State what is wrong and why it matters.
      - If a finding is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.
    - End with the handoff line: "To fix findings: new session: plan fixes from <report path>."

## Notes

- If no actionable vulnerabilities are found, still generate a report stating "No actionable vulnerabilities found". A short or empty-findings report is the ideal result on a well-protected repo: never pad it with generic checklist items to look thorough.
- Findings the owner defers to later are recorded in the work order, not only in the report.
