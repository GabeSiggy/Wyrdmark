#!/usr/bin/env bash
# Downloads GodotSteam, the free add-on that lets the game talk to Steam, into addons/godotsteam/.
#   bash tools/get_steam_addon.sh
# Run it once before you play from Godot or export a build. Without it the game still works, but the
# Party panel can't use Steam. It isn't kept in this public repository because it holds Valve's own file.
set -e
cd "$(dirname "$0")/.."
URL="https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/download/8276/"
SHA256=d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL --retry 3 -o "$TMP/steam.zip" "$URL"
echo "$SHA256  $TMP/steam.zip" | sha256sum --check
unzip -q "$TMP/steam.zip" -d "$TMP/files"
mkdir -p addons/godotsteam
cd "$TMP/files/addons/godotsteam"
# Only what a Windows or Linux PC needs. The editor's own update window is left out.
cp -r godotsteam.gdextension license.md win64 linux64 "$OLDPWD/addons/godotsteam/"
echo "GodotSteam 4.24 is in addons/godotsteam. Restart Godot if it is open."
