#!/usr/bin/env bash
# Staging checkout only. The developer's working files stay as they were.
set -eu
test -f project.godot
test -f packaging/windows.cfg
test ! -e .git
cp packaging/windows.cfg export_presets.cfg
test ! -e ../test-sources
mv tests ../test-sources
mkdir tests
cp ../test-sources/autotest_action.gd* tests/
# Reduce the heaviest scans for a friends-only Windows download.
sed -i 's/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.92/' assets/ui/abilities/*.png.import
find assets/scans -name 'orm.jpg.import' -exec sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' {} +
find assets/models/npcs -name '*_limb_*.jpg.import' -exec sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' {} +
for d in assets/scans/models/{axe,barrel,basket,bucket,candlestick,chest_wood,fire_pit,log,stump,sword,treasure_chest,vase,driftwood,fern,roots} assets/scans/{wool,linen,hide}; do
  if [ -f "$d/normal.jpg.import" ]; then sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' "$d/normal.jpg.import"; fi
done
