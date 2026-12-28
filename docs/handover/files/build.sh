#!/bin/bash
# build.sh <worktree> <zipname> : export with lossy pictures, zip, then restore the import settings
set -e
cd "$1"; G=/tmp/godot/godot
sed -i 's/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.92/' assets/ui/abilities/*.png.import
sed -i "s/^process\/size_limit=0/process\/size_limit=1024/" $(find assets/scans -name "orm.jpg.import")
sed -i "s/^process\/size_limit=0/process\/size_limit=1024/" assets/models/npcs/*_limb_*.jpg.import
for d in axe barrel basket bucket candlestick chest_wood fire_pit log stump sword treasure_chest vase driftwood fern roots; do
  sed -i "s/^process\/size_limit=0/process\/size_limit=1024/" assets/scans/models/$d/normal.jpg.import
done
for d in wool linen hide; do sed -i "s/^process\/size_limit=0/process\/size_limit=1024/" assets/scans/$d/normal.jpg.import; done
timeout 400 $G --headless --path . --import > /tmp/imp.log 2>&1 || true
rm -rf /tmp/out2; mkdir -p /tmp/out2/Wyrdmark
timeout 400 $G --headless --path . --export-release "Windows Desktop" /tmp/out2/Wyrdmark/Wyrdmark.exe > /tmp/export.log 2>&1
grep -iE "SCRIPT ERROR|Parse Error|^ERROR" /tmp/export.log /tmp/imp.log || true
git checkout -q -- assets/ui assets/scans assets/models/npcs
cd /tmp/out2; cp /tmp/out/Wyrdmark/HOW*.txt Wyrdmark/ 
zip -q -6 -r "$2" Wyrdmark; ls -l "$2" Wyrdmark
