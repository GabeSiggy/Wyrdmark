# Legendary relics

## Caster staff and Pirate correction

The earlier PR run flagged V18 for three heroes because the Blender inventory omitted generated looks. The test now builds each generated mesh and counts its triangles. Local heroes-knight, heroes-stormcaller and heroes-seer passed. The 17-case suite including coop-bog and coop-tidebound passed, followed by eight focused checks after trimming the hat.

PR #183 includes #181. Weapon Lab R then 7 or 8 previews The Last Light on Stormcaller or Seer. Old Lanthorn unlocks it in Wispmire for both. The other four trophies still require their Salt Court kills. The remaining 17 looks are starter cosmetics so friends can try them with U. No changes to damage or loot rolls.

Godot passed unit, cosmetics, all six drop cases, both lantern casting tests, the gallery, Captain gestures, Nine Knells and Still Autumn. Recorded all three pistol shots with no sword swing. The gallery includes the underside of the boss hat for first person. Live Steam verification is outstanding.

## Earlier Salt Court pass

Branch `chatgpt/legendary-relics` builds on `chatgpt/relic-armory` (#181). Keep the armory underneath this change when integrating. The reward assignments and guaranteed cosmetic unlocks are provisional design choices.

Open Weapon Lab.cmd, press R, choose 1–3 for the Captain or 4–6 for the Seer, then Y for the yard. C selects Nine Knells, E selects Eye of the Gale and I selects The Last Harvest. P opens the gallery. Lab selections are local previews. In a normal run use U after a qualifying boss kill.

Godot 4.8 passed the targeted suite with `bash tests/check.sh unit cosmetics relic-gallery drop-knight drop-captain drop-seer drop-stormcaller relic-knells relic-autumn relic-seer gesture-captain storm-book salt-senan salt-nine salt-oran salt-dahan`.

Drop tests inject the boss-kill event, round-trip collection data, equip, hit a dummy with mouse input, check effect expiration and unequip. They caught missing world burst definitions for the four new styles, now fixed. Boss tests run separately. Still verify a full party kill, remote weapon alignment, reconnect persistence and effect readability over enemy warnings in a Steam session. No external assets are required.
