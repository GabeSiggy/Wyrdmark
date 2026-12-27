#!/usr/bin/env bash
# Draws the two maps in specs/salt-court/layout/ from the real level.
set -e
cd "$(dirname "$0")/.."
data="$(mktemp)"
"${GODOT:-godot}" --headless --path . -s res://tools/salt_court_map.gd -- "$data" 2>&1 | grep "map:"
python3 tools/salt_court_map.py "$data" specs/salt-court/layout
rm -f "$data"
