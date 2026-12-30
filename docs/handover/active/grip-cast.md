# Days 4–5 • FP4 • REVIEW

## FP5 • REVIEW • PR #144

Gabe reported wrist clipping, a weightless sword and a stationary staff crown. See specs/first-person-view/armature.md. Tested code 455b025fb07f0a29e342208be836773208834e68 on chatgpt/grip-cast, stacked on #142. No merge or party ZIP replacement.

Regenerate assets/models/view_arm.glb from the repo root with Python and bpy 5.3.1 using tools/blender/eye_arm.py. The GLB is included. Godot drives the 19-bone skin with keyed socket paths and procedural joint poses. No separate Blender animation clips or private dependencies. One glove design is shared for now. Knight windup and recovery carry through the combo. Optional --impact-nod adds a 3 mm maximum offset, off by default. Stormcaller now uses a mirrored free hand and a local arc mesh. Remote lightning still uses the existing mirror event.

Local Godot 4.8 passed the eight FP4 cases below plus action-knight, action-storm and eye-route-third. The Knight contact case also passed with --impact-nod. Both Forward+ films completed with zero failures and empty stderr. The first combo had 20 mm minimum modeled clearance across 299 sampled frames in grip space. This is a cuff envelope check, not an exhaustive mesh collision test. The crown marker moved 13.1% of viewport height in the filmed cast. Director Review has local FP5-compare.mp4 (prior on left), FP5-knight.mp4 and FP5-storm.mp4.

Next review the feel at speed, especially wrist overlap from other FOVs and the chest-height crossing. Check remote effects with a Steam party, moving foes, a miss on stairs and a counter. The hit delay remains solo practice only. Full CI pending.

## Previous FP4 checkpoint

Gabe requested the Knight grip/contact and Stormcaller cast studies. Branch chatgpt/grip-cast builds on #142 at e8d8102 on chatgpt/stormcaller-sightlines. Code tested at 284808b0fb947eb9320da0563845ff41478ed78b. See specs/first-person-view/grip-cast.md and FP2–3.

Godot 4.8 passed bash tests/check.sh eye-view eye-start knight-contact eye-route-first eye-action-knight eye-action-storm storm-sight storm-cast. Forward+ yard footage shows the Knight combo (250, 267 and 350 ms solo contact) and an interrupted then completed Lightning Bolt. The first test caught a stationary staff during charge. Fixed the blend and shifted the throw right to clear the reticle. Local videos M3-knight.mp4 and M3-storm.mp4 are optional review material outside Git.

Next review the grip and cast at normal speed, thin the existing close-up bolt effect, test moving and irregular targets and capture stair misses and a counter. Full CI and Steam player feedback pending. The party ZIP stays at 4e371bd. No change to combat timing or online rules. No merge authorized.
