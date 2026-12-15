#!/usr/bin/env bash
# Registers ~/agent-workflow as a native Antigravity plugin and removes legacy
# ~/agent-workflow symlinks in ~/.gemini/GEMINI.md and ~/.agents/skills/.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGINS_DIR="${HOME}/.gemini/config/plugins"
PLUGIN_LINK="${PLUGINS_DIR}/agent-workflow"
LEGACY_RULES="${HOME}/.gemini/GEMINI.md"
LEGACY_SKILLS_DIR="${HOME}/.agents/skills"

mkdir -p "${PLUGINS_DIR}"
ln -sfn "${REPO_DIR}" "${PLUGIN_LINK}"
echo "Linked plugin -> ${PLUGIN_LINK}"

if [ -L "${LEGACY_RULES}" ]; then
  target="$(readlink "${LEGACY_RULES}")"
  case "${target}" in
    "${REPO_DIR}/"*)
      rm "${LEGACY_RULES}"
      echo "Removed legacy symlink ${LEGACY_RULES} -> ${target}"
      ;;
  esac
fi

if [ -d "${LEGACY_SKILLS_DIR}" ]; then
  for entry in "${LEGACY_SKILLS_DIR}"/*; do
    [ -L "${entry}" ] || continue
    target="$(readlink "${entry}")"
    case "${target}" in
      "${REPO_DIR}/skills/"*)
        rm "${entry}"
        echo "Removed legacy symlink ${entry} -> ${target}"
        ;;
    esac
  done
fi
