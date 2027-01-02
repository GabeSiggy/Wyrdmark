# Captain materials

Review on `chatgpt/captain-materials` from main `56ab11ed3bd6e3793e77affb98db611ebee1f538` after PR #183. Separate from the Wardrobe cursor fix #185 and sandbox work. Existing unrelated UIDs left untracked.

[Study and controls](../../../specs/first-person-view/captain-materials.md). CaptainFinish now covers the 22 relics and procedural first-person studies. Knight, Captain, Stormcaller and Seer also have class-specific arm and body fabric or metal profiles. Other Sculpt users retain the original tube frames. Forge one kit per weapon as in the gallery. Keep the glow surface last for EyeWeapon. The stock uses the existing planks scan plus directional grain. Material parameters are visual trials.

Godot 4.8, Forward+, RTX 4070. All 13 checks passed with `bash tests/check.sh unit cosmetics relic-gallery drop-captain gesture-library gesture-captain heroes-knight heroes-seer heroes-stormcaller drop-knight drop-stormcaller drop-seer coop-tidebound`. The rendered spellbook test completed eight releases with zero failures. The four-light study at 1600 × 900 recorded 20 visible draws in A and 24 in B and C. GPU sample variation was too high for an FPS conclusion. No Steam party run. The static scene uses a controlled close-up with equipment shadows and ambient occlusion, independent of the normal first-person camera. Check actual handling in the training yard.

To capture, launch `res://tools/review/captain_light.tscn` in a rendering window with `-- --plates`, adding `--captain-original` for A or `--captain-clean` for B. Copy the four generated .godot/captain-*.png files out before the next pass. The local HTML viewer and gameplay video are review outputs only. The four-class review reel is a local output.

## Rally and gear pass

Captain orders use the raised rapier for a short signal and recover by 0.92 s. Pistol shots keep their independent recoil. A single short-lived light follows the local spell source. The first-person layer does not change world animation, timing, damage or replication.

Godot 4.8 passed 25 checks with `bash tests/check.sh unit cosmetics relic-gallery drop-captain gesture-library gesture-captain heroes-knight heroes-seer heroes-stormcaller drop-knight drop-stormcaller drop-seer coop-tidebound captain-casts seer-casts storm-book hammer-casts relic-knells relic-autumn armory-captain armory-seer relic-lanthorn relic-lanthorn-seer wide-sword wide-hammer`. Rendered Nine Knells, Locksplitter, Scales of Oran and Eye of the Gale in the yard. Then expanded the Captain test to six orders, three shots and one melee release. The second Press Gang did not reliably recruit in the sequence. The isolated guard check supplies one sailor when empty and verifies normal activation. The expanded headless run passed all ten releases. Recheck in a real party, especially overhead readability to other players and low-light glare. No fresh Steam session.

## First-person fittings and release effects

The cached cuff meshes follow the forearm solution in ViewArm. Their spacing comes from tools/blender/eye_arm.py. Retune them when changing the Blender sleeve profiles. RelicArmory adds a metal collar above the grip and sets pins just behind hammer contact. Pistol geometry and hit sockets stay unchanged.

CastFlourish reuses one local mesh per active rig and reads the moving light after pose updates. It draws short accents grouped by spell, without changing world or network effects. The original world impact and coverage shapes remain. This pass covers first-person wrist details and release effects. Individual full-body armor sculpts and a bespoke effect for every ability remain outside this pass.

The same 25 checks passed again. Additional source and cleanup assertions passed on Captain, Knight and Seer. Four 1280 × 720 yard captures passed with Locksplitter, Scales of Oran, Nine Knells and Eye of the Gale. Repeat with --relic=16, 19, 3 and 5 respectively, using the class spellbook tests for the first three and storm-cast for the last. Test low-light readability and network play with a real party next.

## Default body armor • 2027-01-01

![Previous lineup above, revised lineup below](../../../specs/first-person-view/body-armor-comparison.jpg)

ClassModel now mounts original Godot meshes on existing bones. BodyArmor builds the Knight shoulders, cuirass, Captain baldric, Stormcaller and Seer mantles, belts and greaves. Tidebound builds the Captain's sea-worn mask and articulated-looking shells. The Captain still borrows the Knight base. Each heavy class's private Skin tucks the underlying shoulder geometry into the new guards. Check bind names and rest dimensions after any GLB replacement. All new fittings are rigid attachments. They inherit body scale but do not simulate cloth. Their fixed metal and leather colors complement the existing dyed surfaces.

Capture with Godot 4.8 in a rendering window at 1920 × 1080, fixed 60 fps, scene `res://tools/review/body_armor.tscn`. Append `-- --turntable` to write 300 frames into .godot/body-turn for 30 fps playback. The four stills in .godot/body-0.png through body-3.png show team distance, lineup and pairs. The review scene uses controlled lighting and frozen poses. Check actual running, crouching, extreme proportions, overlapping weapons and dungeon lighting next.

The earlier 25 checks plus characters and tidebound passed. After a final cape material, belt, chain and folded leaf adjustment, cosmetics, heroes-knight, heroes-seer, heroes-stormcaller and tidebound passed again. The cosmetics test checks default outfit and helmet attachment swaps. No live Steam party or frame-time benchmark. Review video remains local. No downloaded model or texture. [Reference for armor and leather construction](https://80.lv/articles/crafting-lies-of-p-inspired-mysterious-knight-with-zbrush-substance-3d).

## Knight shoulder revision

Gabe prefers the original imported helmet. Keep it and replace the upward shoulder blades with three overlapping plates per side. The armor follows the outfit and the original helmet follows the head slot. The earlier lineup above predates this change. Use both `--turntable --knight-only` after the argument separator for the focused review. Cosmetics, heroes-knight, tidebound, drop-knight, relic-knells and wide-sword passed.

![Superseded design left, restored helmet and lowered shoulders right](../../../specs/first-person-view/knight-shoulders.jpg)

## Officer, Stormcaller and Seer • 2027-01-01

Continues f6dd7f1c04e03c776330a66eb069a940b28291a5 on the same branch. Keep the approved Knight. The Ring Street timing work in #187 owns combat tuning.

![Default wardrobe before and after, top to bottom](../../../specs/first-person-view/court-garments.jpg)

The Captain now wears a separate skinned torso and split officer coat with two different shoulders. CourtTailor extracts the animated limbs from the Knight mesh once. This replaces the previous trick of shrinking borrowed shoulder binds for the Captain. The Knight still uses that technique. Keep the shared skeleton, legacy external anchor and gameplay sockets. The Stormcaller has a separate face shader, an embroidered cape and silver trim. The Seer has a cheek ruff, branching mantle and second hem. The garments share immutable patterns and follow the existing bones. Local velocity and action impulses move their edges. This is approximate cloth, so deep crouches and extreme body sizes need clipping checks. Recheck bone IDs, skin bindings, triangle indices and garment seams if replacing the GLBs. No new downloads.

The reuse scan against 56ab11e pointed to the existing Godot tools. Retained ClassModel, SurfaceTool, Sculpt, scans, sway chains, animation tree, HitLook and the local light and damage signals. The 84 active abilities for these four classes each have a release profile. Related abilities share drawing routines. One short accent at a time follows confirmed local hits with the default hit setting. Existing hit preferences, world telegraphs and network messages remain intact. No Grief Binder work.

Capture body_armor.tscn at 1920 × 1080 with --fixed-fps 60 and -- --turntable --motion to see in-place running, action and recovery. Encode the 300 frames at 60 fps. Use cast_atlas.tscn at the same resolution to draw all active releases in isolation in .godot/cast-atlas. Encode its 360 frames at 30 fps. The atlas is a slowed inspection aid and does not test ability execution. The separate training-yard videos exercise live casts.

The same 27 checks from the armor review passed. After the face and outfit assertions, nine focused tests passed. After the hem response, seven final checks passed including the three hero checks, cosmetics, tidebound, gesture-library and coop-tidebound. Atlas rendered 84 of 84. The yard recorded 10 Captain, 10 Seer and 6 Knight releases and passed the Stormcaller casting sequence. No live Steam session, low-light performance benchmark or exhaustive in-combat playthrough of all 84 abilities. Next verify garment clearance with alternate character proportions and quick turns. Videos remain local.

## Faces and attention in the Great Sluice

Continues PR #186 from 7f355a232c34b9b3a0b9f2bff02f0afac557679b on chatgpt/captain-materials. [Hall capture](../../../specs/first-person-view/hall-portraits.jpg). Stormcaller cheek and lip shaping, separate lightning and eye shading, Seer focus-linked eyes, Captain mask detailing and staggered head, neck and chest tracking. Knight armor unchanged. Eyelids are a material effect. Keep lid controls on individual materials because instance parameters clash with aura across head surfaces. Recheck rest coordinates if heads are re-exported. Cached replacement heads retain skin weights but do not copy imported LODs. Profile crowded scenes before rollout.

Run tools/review/hall_portraits.tscn at 1600x900 with --fixed-fps 60 and -- --motion. Uses the trial room and its stage lights with combat paused. Portraits and 300 turn frames go under .godot. The review schedules one blink mid-turn per caster. Checked closed and open frames after fixing the aura conflict. Eight checks passed on Godot 4.8 including heroes-knight, heroes-seer, heroes-stormcaller, cosmetics, gesture-library, tidebound, hub and coop-tidebound. No Steam session. Next inspect moving silhouettes in other rooms and alternate headwear.

## Human Captain

Supersedes the mask in earlier captures. [Daylight and Great Sluice](../../../specs/first-person-view/human-captain.jpg). The smaller, raised tricorn leaves the face exposed. Adapted the Stormcaller human geometry to the sword rig with natural blinking eyes, a broader jaw and light stubble. Preserves selected hair and beard. No weapon or combat changes. Recheck binding and eye coordinates after any hero re-export. Body armor review accepts -- --captain for daylight angles. Hall portraits view 3 is the Great Sluice close-up. Same eight checks passed again including wardrobe and local co-op. Alternate hair, beard and marking combinations still need visual inspection.

## Tricorn and full beard

[Captain front and profile](../../../specs/first-person-view/captain-beard.jpg). Default tricorn now treats beard 0 as the full beard. Other headwear and explicit beard styles keep their selection. A private skin binding widens and lengthens the hanging hair on the Captain only. Reviewed daylight angles and Great Sluice turn with hall_portraits.tscn -- --motion --captain at 60 fps. Dark hair loses definition in this hall. Cosmetics, heroes-knight, tidebound and coop-tidebound passed. Check other collars during combat.

## Half-curled felt hat

[Front and profile](../../../specs/first-person-view/captain-plume.jpg). The Captain's default now has a wide felt brim rolled up at the plume, a brass skull pin and a scarlet feather. Kept the SaltTricorn node name for compatibility. The plume moves with the hat and has no independent simulation. Reviewed body_armor.tscn -- --captain and hall_portraits.tscn -- --motion --captain. The brim shadows the eyes on turns in the hall. Cosmetics, heroes-knight, tidebound and coop-tidebound passed.

## Officer equipment and offhand animation

Continues dfc3dd2 on chatgpt/captain-materials in #186. [Godot captures](../../../specs/first-person-view/officer-kit.jpg). The class hat uses longer locks for hair choice 1 and adds silver and brass rings to the full beard. The face has localized wear. The feather has a damped response to motion and gusts. Added stitched brim, cuffs, pouches, holster and separate moving coat tails. No save changes.

The standard third-person Captain now shares the first-person weapon designs. OfficerArms draws the rapier once on appearance. Offhand shots use the existing mirrored action route with offhand_shot. Only the left arm reaches, aims, recoils and returns. Shot presentation peaks .25 s after the action. No damage or cooldown changes. Charge stones move to the guard. Alternate relic meshes keep their own appearances. Verify holster clearance on unusual builds, check co-op aim at elevation and review timing on live Steam. This is a visual reach toward local forward, not a networked aim solution.

Godot 4.8. Eleven checks passed including the three heroes, tidebound, cosmetics, gesture-captain, armory-captain, eye-captain, drop-captain, coop-tidebound and hub. After delaying flash allocation until equip, action-captain, captain, armory-captain, cosmetics and coop-tidebound passed. Review body_armor.tscn at 1920x1080 fixed 60 fps with -- --officer --movie for 660 scripted frames under .godot/officer. Training Yard -- --autotest=captain --class=wreck_captain --film recorded 544 frames at 30 fps. Both silent MP4s stay local. The crew can obscure the third-person camera during the two Powder Run shots.

## Captain proportions

[Original left, revised right](../../../specs/first-person-view/captain-proportions.jpg). Compared original, 15% and 24% larger heads at 8 m, 4.55 m and close up. Chose 20% with a 14 mm local lift and roughly 10% overall increase to the default hat. The head modifier is exclusive to the Captain. No camera or hitbox edits. Reviewed the scripted turn and attacks in body_armor.tscn with --officer --movie. Tidebound, eye-captain, gesture-captain, cosmetics and coop-tidebound passed. Alternate helmets still need visual review.

## Captain shoulder articulation

[Before left and after right](../../../specs/first-person-view/officer-shoulders.jpg). Both plate bones follow the upper arms after sword and offhand adjustments. Follow 62% of swing with a 0.97 radian cap, ignoring twist. Reviewed running, discharge, swings and recovery in the officer movie. Added a regression check for offhand lift with an unchanged sword pose. Tidebound, cosmetics, gesture-captain, eye-captain and coop-tidebound passed. No collision or attack changes.

## Armory review

[Review and gallery instructions](../../../specs/first-person-view/armory-review.md). Expanded the review to 35 models and inspected front and back captures. Corrected mirrored blade faces and replaced the rod-built heavy axe head. Heavy axe, sword, glaive, hammer, lab-moon, lab-thorn, relic-harvest, relic-gallery, wide-sword and armory-knight passed. Remaining shape suggestions are proposals. The offline gallery stays local.
