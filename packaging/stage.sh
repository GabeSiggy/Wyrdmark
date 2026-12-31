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
cp ../test-sources/autotest_{action,visits,glass_party}.gd* tests/
if [[ "${CAMERA_REVIEW:-0}" == 1 ]]; then
  cp ../test-sources/autotest_{eye_route,party_camera,route_input_check,knight_contact}.gd* tests/
fi
test ! -e ../tool-sources
mv tools ../tool-sources
mkdir -p tools/creative/widow
cp ../tool-sources/shadow_twins.gd* tools/
cp ../tool-sources/creative/{kit.gd,arrival.gd,overlook.gd,autumn.gd,autumn.gdshader,glassmere_path.gd} tools/creative/
cp ../tool-sources/creative/widow/{grove,spider}.gd tools/creative/widow/
cp -r ../tool-sources/creative/party tools/creative/
# Reduce the heaviest scans for a friends-only Windows download.
sed -i 's/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.92/' assets/ui/abilities/*.png.import
find assets/scans -name 'orm.jpg.import' -exec sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' {} +
find assets/models/npcs -name '*_limb_*.jpg.import' -exec sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' {} +
for d in assets/scans/models/{axe,barrel,basket,bucket,candlestick,chest_wood,fire_pit,log,stump,sword,treasure_chest,vase,driftwood,fern,roots} assets/scans/{wool,linen,hide}; do
  if [ -f "$d/normal.jpg.import" ]; then sed -i 's/^process\/size_limit=0/process\/size_limit=1024/' "$d/normal.jpg.import"; fi
done
# Windows playtest budget. Only limit the staged textures, never authoring sources.
find assets/pbr/hawmoor -name '*.jpg.import' -exec sed -i 's/^compress\/mode=.*/compress\/mode=2/;s/^process\/size_limit=.*/process\/size_limit=2048/' {} +
find assets/scans -name 'normal.jpg.import' -exec sed -i 's/^process\/size_limit=.*/process\/size_limit=1024/' {} +
