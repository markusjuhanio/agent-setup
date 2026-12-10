#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGY_DIR="${HOME}/.gemini/antigravity"
SKILLS_DIR="${AGY_DIR}/skills"

mkdir -p "${AGY_DIR}" "${SKILLS_DIR}"

ln -sfn "${REPO_DIR}/global-rules.md" "${AGY_DIR}/GEMINI.md"

for skill_dir in "${REPO_DIR}"/skills/*/; do
  skill_name="$(basename "${skill_dir}")"
  ln -sfn "${skill_dir%/}" "${SKILLS_DIR}/${skill_name}"
done

echo "Synced global-rules.md -> ${AGY_DIR}/GEMINI.md"
echo "Synced skills -> ${SKILLS_DIR}/"
