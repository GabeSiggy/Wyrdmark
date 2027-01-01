# Captain materials

Review on `chatgpt/captain-materials` from main `56ab11ed3bd6e3793e77affb98db611ebee1f538` after PR #183. Separate from the Wardrobe cursor fix #185 and sandbox work. Existing unrelated UIDs left untracked.

[Study and controls](../../../specs/first-person-view/captain-materials.md). CaptainFinish now covers the 22 relics and procedural first-person studies. Knight, Captain, Stormcaller and Seer also have class-specific arm and body fabric or metal profiles. Other Sculpt users retain the original tube frames. Forge one kit per weapon as in the gallery. Keep the glow surface last for EyeWeapon. The stock uses the existing planks scan plus directional grain. Material parameters are visual trials.

Godot 4.8, Forward+, RTX 4070. All 13 checks passed with `bash tests/check.sh unit cosmetics relic-gallery drop-captain gesture-library gesture-captain heroes-knight heroes-seer heroes-stormcaller drop-knight drop-stormcaller drop-seer coop-tidebound`. The rendered spellbook test completed eight releases with zero failures. The four-light study at 1600 × 900 recorded 20 visible draws in A and 24 in B and C. GPU sample variation was too high for an FPS conclusion. No Steam party run. The static scene uses a controlled close-up with equipment shadows and ambient occlusion, independent of the normal first-person camera. Check actual handling in the training yard.

To capture, launch `res://tools/review/captain_light.tscn` in a rendering window with `-- --plates`, adding `--captain-original` for A or `--captain-clean` for B. Copy the four generated .godot/captain-*.png files out before the next pass. The local HTML viewer and gameplay video are review outputs only. The four-class review reel is a local output.

## Rally and gear pass

Captain orders use the raised rapier for a short signal and recover by 0.92 s. Pistol shots keep their independent recoil. A single short-lived light follows the local spell source. The first-person layer does not change world animation, timing, damage or replication.

Godot 4.8 passed 25 checks with `bash tests/check.sh unit cosmetics relic-gallery drop-captain gesture-library gesture-captain heroes-knight heroes-seer heroes-stormcaller drop-knight drop-stormcaller drop-seer coop-tidebound captain-casts seer-casts storm-book hammer-casts relic-knells relic-autumn armory-captain armory-seer relic-lanthorn relic-lanthorn-seer wide-sword wide-hammer`. Rendered Nine Knells, Locksplitter, Scales of Oran and Eye of the Gale in the yard. Then expanded the Captain test to six orders, three shots and one melee release. The second Press Gang did not reliably recruit in the sequence. The isolated guard check supplies one sailor when empty and verifies normal activation. The expanded headless run passed all ten releases. Recheck in a real party, especially overhead readability to other players and low-light glare. No fresh Steam session.
