#!/bin/bash
# Merge the canonical hooks block (~/agent-setup/config/hooks.json) into
# ~/.config/devin/config.json. Every other key (permissions, agent, theme,
# org_id) is left untouched — Devin writes those itself. Run after editing
# config/hooks.json, and once on a new machine after cloning agent-setup.
# Usage: sync-devin-config.sh
set -euo pipefail

CONFIG="$HOME/.config/devin/config.json"
HOOKS="$HOME/agent-setup/config/hooks.json"

for f in "$CONFIG" "$HOOKS"; do
    [ -f "$f" ] || { echo "missing: $f" >&2; exit 1; }
done

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
jq -se 'if (.[0]|type)=="object" and (.[1]|type)=="object" then .[0] + {hooks: .[1]} else error("config or hooks file is empty or not a JSON object") end' "$CONFIG" "$HOOKS" > "$tmp"
jq empty "$tmp"
mv "$tmp" "$CONFIG"
echo "hooks synced into $CONFIG"
