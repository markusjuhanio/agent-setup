#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GEMINI_DIR="${HOME}/.gemini"
AGENTS_SKILLS_DIR="${HOME}/.agents/skills"

mkdir -p "${GEMINI_DIR}" "${AGENTS_SKILLS_DIR}"

ln -sfn "${REPO_DIR}/global-rules.md" "${GEMINI_DIR}/GEMINI.md"

for skill_dir in "${REPO_DIR}"/skills/*/; do
  skill_name="$(basename "${skill_dir}")"
  ln -sfn "${skill_dir%/}" "${AGENTS_SKILLS_DIR}/${skill_name}"
done

echo "Synced global-rules.md -> ${GEMINI_DIR}/GEMINI.md"
echo "Synced skills -> ${AGENTS_SKILLS_DIR}/"
