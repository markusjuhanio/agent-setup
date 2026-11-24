#!/bin/bash
# UserPromptSubmit hook: injects a plain-English reminder into the agent's context
# on every prompt (global-rules.md LANGUAGE). The owner is not a native English
# speaker — the reminder keeps chat answers in short, common-word sentences.
# Usage: called by the UserPromptSubmit hook; reads the hook JSON on stdin (unused).
set -euo pipefail

cat <<'EOF'
{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Answer in plain English — the owner is not a native speaker: short sentences, common words, no jargon or idioms. Keep the answer short and easy to understand — summarize, do not explain more than asked."}}
EOF
