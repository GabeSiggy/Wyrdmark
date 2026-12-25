# Spec: character models and boss tells

Draft, 2026-12-20. Gabriel asked for "some models for the classes, the enemies, and especially the bosses" and for **telegraphed abilities**: for example Brannoc visibly winding up a harpoon, and a clear "sucking the whole room in" effect when Morrigh Devours. \[Guess\] marks a call made without Gabriel.

## Words used here

- **Model:** the shape you see for a character. Until now every enemy was a plain capsule (a pill shape) with a yellow bar for a face.
- **Joint:** a pivot point on a model, like a shoulder. Turning a joint moves everything hung on it (the arm, the hand, the harpoon).
- **Pose:** a set of joint angles, such as "harpoon raised behind the head".
- **Tell:** what a boss visibly does before an attack lands, so you can read it and react. The red ground shapes (telegraphs) say *where* a hit lands; the tell says *what is coming*.

## Goals

- Bosses look like who they are: a drowned sea giant, a starving rune-eating hag, a ghostly jarl.
- Every boss ability you must react to has a tell you can read without looking at the cast bar.
- Stay cheap enough for the weak laptop (constitution rule): simple shapes, no textures, no extra lights, no heavy shaders.

**Trash and classes (VT2, VT3):** every trash type gets its own look (Ebbwalker raiders with axe and shield, harpooners, tidecallers with a water-orb staff, Drowned Huscarls with a Dane axe, wights, wailing keeners, skeletons, stone Runeward Sentinels, kelp stranglers, saltwyrm hatchlings, skerry crabs, see-through Wild Hunt hounds). Their specials get small tells: the axe rises and glows before Boarding Axe or Huscarl Chop, the harpoon is drawn back before Harpoon, the staff is raised before Brine Bolt, keeners spread their arms to Keen, stranglers reach out, hatchlings rear back to Spray, crabs pull their claws in to Shell Up. The player sees their class: Barrow Knight in grave-iron plate with a glowing visor and greatsword, Ogham Seer in a green robe and leaf hood with an Ogham-notched staff, Stormcaller in a blue hooded robe with a storm-glass staff.

**Out of scope for now:** imported 3D art, skeletal animation files, sound, the group-only mechanics that aren't built yet (Chained Harpoon, Feast; their tells come with them).

## Look

- **Built from simple shapes in code** (boxes, balls, rods, rings), like the levels (A4), until each one is remade in Blender (V15, V18, V23). Low-poly and chunky, readable from far away. \[Guess\]
- Colours come from each boss's `body_color` in its `.tres` for the main cloth, so the Soaked blue tint still shows on it.
- Norse and Celtic flavour: iron helms, mail, hull planks and whalebone for the Ebbwalkers' giant, Ogham-style glowing runes for Morrigh, a crown and long beard for the Barrow King.

| Boss | Model |
| --- | --- |
| Brannoc the Wreck-Warden | Hunched sea giant, drowned grey-green skin, kelp beard, iron helm with whalebone horns. Ship's hull planks strapped on as armour, barnacles, a broken mast with a torn sail on his back. **Harpoon** in the right hand, **anchor** in the left. |
| Morrigh the Rune-Eater | Tall starved hag who floats above the floor. Tattered purple robe, skull face under a deep hood with glowing eyes, a **hinged jaw**, long thin arms with claws. Stolen runes circle her. |
| Hrafnkel the Unwritten | Ghostly jarl in a long mail coat and sea-blue cloak, round shield on his back, conical helm under a gold **crown**, long white beard, glowing eyes, the glowing **Unwritten Blade** in his right hand. |

## Tells

Every tell starts when the ability's cast or red telegraph starts, and its release happens when the damage lands. Tells only change what you see. They never change damage, timing, hit areas or who gets hit.

| Boss | Ability | Tell |
| --- | --- | --- |
| Brannoc | Harpoon Volley (3s cast) | He raises the harpoon behind his head and points it at you. The barbs heat up orange and an orange **aim line** runs from the tip to you, getting brighter over the cast. On release the arm snaps forward and 7 harpoons fly: one at you (or into the Wreckage pile you hide behind), six scattered around you. |
| Brannoc | Hullsmash (1.8s cone) | He lifts the anchor high over his head, spear arm raised beside it, then slams it down in front of him as the cone fills. Dust bursts where it lands. |
| Brannoc | Wreck Toss (2s circle) | He hoists a chunk of hull overhead and lobs it. You can watch it fly in an arc and land as the circle fills. |
| Brannoc | Undertow | He reaches out with both arms and drags them back through the water as you are pulled in. |
| Morrigh | Devour (3s cast) | She throws her arms wide, tips her head back and her jaw gapes open, glowing from inside. **The room is sucked in:** you drift slowly toward her (your casts keep going), purple streaks and loose runes stream from the arena's edge, spiralling faster and faster into her mouth, while purple rings on the floor shrink in toward her. Her orbiting runes speed up and close in. When the cast ends her jaw snaps shut; 1s later she thrusts her claws at you to throw the ability back. |
| Morrigh | Rune-Hex | A claw flick; the bolt leaves from her mouth. |
| Morrigh | Gorge | Jaw open, arms wide while the glyphs stream into her mouth. |
| Hrafnkel | Unwritten Blade (1.6s cone) | The sword rises over his right shoulder and glows brighter, then sweeps across. |
| Hrafnkel | Stormbrand | He raises his left hand to the sky and lightning crackles up from it. |
| Hrafnkel | Judgment of the Dead | He turns and points the blade at you. |
| Hrafnkel | Tidal Crown | Both arms raised, the crown blazes for 2.5s before the wave. |
| All | Auto attack | A quick swing of the weapon arm. |

## Requirements

- **V1 Boss models.** GIVEN a boss spawns, WHEN it is shown, THEN it uses its posable model instead of the capsule, with the same collision shape, target rings and name label.
- **V2 Soaked still shows.** GIVEN a boss with a model, WHEN it is Soaked, THEN the model's main cloth turns blue as the capsule did.
- **V3 Laptop budget.** GIVEN any model or tell, THEN it uses only built-in simple meshes and plain materials: no textures, no lights, no custom shaders. A model has about 60 parts at most and the Devour effect has about 150 moving pieces at most. \[Guess\]
- **V4 Alive at rest.** GIVEN a model, WHEN its owner stands still, THEN it sways slightly; WHEN its owner walks, THEN its legs and arms swing; floating models (Morrigh) bob up and down.
- **V5 Tells match timing.** GIVEN a boss ability with a tell, WHEN the cast or telegraph starts, THEN the wind-up starts; WHEN the damage lands, THEN the release plays. Tells never change damage, timing, hit areas or targets.
- **V6 Harpoon Volley tell.** GIVEN Brannoc starts Harpoon Volley, WHEN the cast runs, THEN he raises the harpoon behind his head, points it at the target, the barbs glow and an aim line to the target brightens; WHEN it fires, THEN harpoons fly to the target (or the blocking Wreckage pile) and around them.
- **V7 Brannoc's other tells.** Hullsmash lifts the anchor overhead then slams; Wreck Toss lobs a visible piece of hull that lands when the circle fills; Undertow drags his arms back through the water.
- **V8 Devour tell.** GIVEN Morrigh starts Devour, WHEN the cast runs, THEN her arms open, her jaw gapes and streaks and runes are pulled from across the arena into her mouth while rings shrink toward her; WHEN it ends, THEN her jaw snaps shut, and the throw-back thrusts her claws at the target. During the cast players are also dragged slowly toward her (`devour_pull_speed`, 1.5m per second \[Guess\], stopping `devour_pull_stop_distance` 3m from her, in `morrigh.tres`). You can walk against it. The pull never interrupts a cast and does not count as moving, so casts that need you to stand still keep going (Gabriel, 2026-12-20).
- **V9 Hrafnkel's tells.** Unwritten Blade raises then sweeps the sword; Stormbrand raises a crackling hand; Judgment points the blade at the judged; Tidal Crown raises both arms as the crown blazes.
- **V10 Clean stop.** GIVEN a tell is playing, WHEN the boss resets (wipe) or dies, THEN the wind-up, aim line and Devour effect stop at once.
- **V11 Screenshot check.** GIVEN `--autotest=models` runs with a window, THEN it saves a screenshot of every boss at rest and mid-tell; under `--headless` it plays every tell once to catch script errors.
- **V12 Trash models.** GIVEN a trash enemy spawns, THEN it uses a model for its family (Ebbwalkers, Barrow dead, Tide beasts, Rune constructs, the Wild Hunt), with tells for its special (axe raised for Boarding Axe, harpoon drawn back for Harpoon, and so on).
- **V13 Class models.** GIVEN the player picks a class, THEN they see a model for it (Barrow Knight, Ogham Seer, Stormcaller) that poses when abilities are cast.
- **V14 Future tells.** GIVEN a new boss ability is built (Chained Harpoon, Feast, Wispmire's bosses), THEN it comes with a tell in this style.

- **V15 Models made in Blender.** GIVEN an enemy's `.tres` names a `rigged_model`, WHEN it spawns, THEN it uses that Blender model with the same collision shape, target rings, Soaked tint, weapon glow and tells as before. Leaving the field empty brings the shapes-in-code model back. Enemies change over one at a time.
- **V16 Laptop budget for Blender models.** GIVEN a rigged trash model, THEN it is one mesh with at most 4 materials, 15,000 triangles and no picture files. \[Guess\] This replaces V3 for these models.
- **V17 Real movement.** GIVEN a rigged trash model, THEN it has the animations idle, run, windup, release, swing and death. Knees and elbows bend, feet stay on the ground, and the wind-up fits the cast time (V5). WHEN it dies, THEN it falls over and lies still for a moment instead of being squashed flat. Death stays look-only: the enemy stops fighting, blocking and being a target at the same instant as before.

- **V18 Heroes made in Blender.** GIVEN any class and any look (build, height, skin, hair, beard, face paint, outfit, head, weapon, dyes), THEN the player's model is put together from Blender parts named `<slot>_<key>`, all on that class's skeleton. Every item in the cosmetics catalog has its part. This replaces the shapes-in-code class models (V13) and keeps the cosmetics rules K3, K7, K8 and K10.
- **V19 Movement you can read.** WHEN the player moves, THEN the legs run the way they move (forward, back, left, right and in between) at a pace that fits the speed. A jump has its own pose, and resting goes down low: on one knee, or sunk close to the ground for the floating Stormcaller (V30). Friends see the same.
- **V20 Every ability moves the body.** WHEN an ability fires, THEN the model swings, throws, thrusts, slams or guards, from how the ability is aimed. The motion starts at once and never delays the hit. Standing still, the whole body joins in; running, the legs keep running. WHILE a cast bar runs, the model holds a casting pose and its staff glows brighter.
- **V21 Falling.** WHEN the player dies, THEN the model falls on its back and lies there until they stand up again. Rules around death don't change.
- **V22 Laptop budget for heroes.** GIVEN any look, THEN the model has at most 23,000 triangles and only the shared surface pictures (V27). \[Guess\] It was 20,000 before the weapons got moving parts (weapons spec W5). Capes, long hair, braids and beards sway with Godot's own spring bones.
- **V23 Bosses made in Blender.** GIVEN Brannoc, Morrigh or Hrafnkel spawns, THEN they use a Blender model with the look, body colour and Soaked tint above. Their fights, sizes, hit areas and timings don't change. The name label sits above the mast, bone crown or helm.
- **V24 Boss tells on a skeleton.** GIVEN a boss tell (V5 to V11), THEN it is an animation stretched to the cast time: the wind-up is up after at most 80% of the cast and waits there until the hit lands. An auto attack swing never cuts a tell short. Every tell still plays by name for friends online.
- **V25 Bosses fall.** WHEN a boss dies, THEN Brannoc drops to his knees and falls on his face, Morrigh crumples and her runes drop to the floor, and Hrafnkel kneels on his sword. The body stays for 1.6s after that. \[Guess\] Loot, walls and the clear time don't wait for it.
- **V26 Laptop budget for bosses.** GIVEN a boss, THEN the model has at most 26,000 triangles, 9 separate pieces and only the shared surface pictures (V27). \[Guess\] Only one boss is fought at a time. Sails, robes, cloaks, hair and beards sway with spring bones.
- **V27 Each material looks like itself.** GIVEN a class or a Saltgrave boss, THEN its metal, wood, cloth, leather, skin, bone, rope, hair and stone each have their own grain, bumps and shine, so nothing reads as modelling clay. Edges are worn lighter and creases darker. Bosses are more stained than players. \[Guess\] Dyes, body colours and the Soaked tint still show through.
- **V28 Laptop budget for surfaces.** GIVEN any class or boss, THEN all of them share one set of at most 13 surfaces, each two pictures of 512 by 512. \[Guess\] A script draws the pictures, so nothing is downloaded or licensed.
- **V29 No two classes share a body.** GIVEN two different classes, THEN each has its own model, silhouette and way of standing, so you can tell them apart by shape alone. A class doesn't have to be human. Skin tone choices are colours that suit the body: fur for the Seer, pale and ghostly skin for the Stormcaller. This touches class identity rules I1 and I2 (own fantasy, no need to match). It changes looks only: hit areas, speed and cast times stay the same for all.
- **V30 The three bodies.** The **Ogham Seer** is a stag-folk druid: antlers, long muzzle, hooves, a leaf mantle and a small standing stone on the back. The **Stormcaller** is the floating spirit of a wizard whose own lightning is eating him, from the hands and feet inward: crooked hat, long beard, torn robes, and hands and feet that are already lightning, whatever he wears. He never touches the ground, and his legs drift behind a move. The **Barrow Knight** is a grave-cursed lancer: a dragon-shaped helm with cold burning eyes, winged shoulders with skulls, a cape cut like folded wings, and a runed glaive.
- **V31 Leap.** WHEN the Barrow Knight uses a ground-aimed ability standing still, THEN the model hops up and comes down with the blow. \[Guess\] Only the model leaves the ground: the player, the hit and its timing don't move.

- **V32 Overload.** GIVEN a Stormcaller with the Static passive, THEN the hands and feet burn brighter with every stack. WHEN Static is full (Overload ready), THEN the arms and legs dissolve and he becomes a ball of lightning, with his head and torso in the middle. Bolts crawl over it and snap away at enemies near him, the ground and the air. WHEN he spends the Overload or dies, THEN the ball bursts outward and his body comes back. Friends see the same. It is a look only: the bolts of the ball hit nothing, and size, speed and hit area don't change. \[Guess\] The ball stays for as long as the Overload is ready. The glow is steady and only the thin bolts jump about, so the screen never blinks.

## Design (Godot)

| Piece | What it does |
| --- | --- |
| `scripts/models/character_model.gd` (`CharacterModel`) | Base for every model. Joints, markers (points such as a harpoon tip or a mouth), `pose()` to turn joints over time and hold, `strike()` for a quick pose that relaxes by itself, idle sway, walk swing, floating. Mesh and material shortcuts. |
| `scripts/models/brannoc_model.gd`, `morrigh_model.gd`, `hrafnkel_model.gd` | Load each boss and hold its tells as named functions (`windup_harpoon`, `devour_inhale` and so on). |
| `scripts/models/rigged_boss_model.gd` (`RiggedBossModel`) | Base for the three bosses (V23 to V26): loads the Blender file, gives each boss its own glowing materials, plays, stretches and holds animations. |
| `scripts/models/sway.gd` (`Sway`) | Spring bones for cloth, hair and beards. Used by the bosses and the classes. |
| `scripts/models/overload_ball.gd` (`OverloadBall`) | The ball of lightning: a glowing shell and bolts that are redrawn every frame (V32). |
| `scripts/models/surfaces.gd` (`Surfaces`) | Which surface each material name wears, how big its pattern is, how metallic and how bumpy (V27). |
| `tools/make_surfaces.py` | Draws the surface pictures in `assets/textures/surfaces/` (V28). |
| `scripts/models/devour_vortex.gd` (`DevourVortex`) | The Devour room-suck effect: thin glowing boxes and rune tiles spiralling into her mouth, and three shrinking floor rings. Frees itself when done. |
| `scripts/models/humanoid_model.gd` (`HumanoidModel`) | Shared people-shaped body plus helms, hoods, beards and weapons. |
| `scripts/models/trash_model.gd` (`TrashModel`) | One look per trash type, `windup_special()` when a special's cast starts and `release_special()` when it lands (V12). |
| `scripts/models/class_model.gd` (`ClassModel`) | The player's class model (V18 to V22): picks the parts, dyes them, mixes the animations and lets capes and hair sway. |
| `scripts/models/rigged_trash_model.gd` (`RiggedTrashModel`) | Plays a Blender model's animations for the same tells (V15 to V17). |
| `tools/blender/kit.py` | Shared Blender pieces: tubes, plates, tufts, painted-in shadows, skeleton, poses, export. |
| `tools/blender/figure.py` | The shared body: measures, skeleton, sleeves, hands, boots, skirts and the walk. Classes and bosses are fitted to it. |
| `tools/blender/brannoc.py`, `morrigh.py`, `hrafnkel.py` | One script per boss. Each writes `assets/models/<boss>.glb`. |
| `tools/blender/ebbwalker_raider.py` | The Ebbwalker Raider: every shape, colour and pose as numbers. Writes `assets/models/ebbwalker_raider.glb`. |
| `tools/blender/heroes.py` | The three classes: the wardrobe everyone shares, and every movement. Writes `assets/models/heroes/<class>.glb`. `python heroes.py stormcaller` makes just one. |
| `tools/blender/knight_body.py`, `seer_body.py`, `storm_body.py` | What is only one class's: body, head, own outfit, and how it moves differently (V29 to V32). The weapons are in `weapons.py` ([weapons spec](../weapons/spec.md)). |
| `ClassData.model`, `skin_tones`, `start_look` | Which model a class uses, its skin colours, and the look a new character starts with. |
| `tests/autotest_heroes.gd` | Runs, jumps, strikes, casts, rests, dies and stands up again as each class (V18 to V22). |
| `tests/autotest_bosses.gd` | Budget, walking, wind-ups that hold, and falling, for each boss (V23 to V26). |
| `EnemyBase._make_model()` | Returns a model or `null`. `null` keeps the old capsule (training dummies). |
| Boss scripts | Call the tell at the start of each ability and the release when its damage lands. `BossBase` swings on auto attacks and stops tells on reset and death. |
| `tests/autotest_models.gd` | The V11 screenshot run, plus a lineup of every trash type and the three classes. |

Tell sizes and angles are look-only values, so they live in the model scripts, not in `data/`. Everything that changes gameplay (cast times, damage, hit areas) still comes from the boss `.tres` files.

## Tasks

1. **VT1** Model frame, the three Saltgrave boss models and their tells, the screenshot autotest. (V1 to V11)
2. **VT2** Trash models for each family, with tells for each special. (V12)
3. **VT3** Class models for the player, posing on casts. (V13)
4. **VT4** Tells for Chained Harpoon and Feast when the duo and trio versions are built (dungeon spec DT5, DT7). (V14)
5. **VT5** Trial of a Blender-made enemy: the Ebbwalker Raider. (V15, V16, V17) *Built.* Gabriel said yes to the rest (2026-12-25): classes first, then the bosses.
6. **VT6** The three classes in Blender, with every wardrobe look. (V18 to V22) *Built.*
7. **VT7** Brannoc, Morrigh and Hrafnkel in Blender, with every tell. (V23 to V26) *Built.*
8. **VT9** Surfaces, worn edges and stains for the bosses and the classes. (V27, V28) *Built.*
9. **VT10** A body of its own for each class. (V29 to V32, cosmetics K20) *Built.*
10. **VT8** The other trash enemies in Blender.

## How to change a Blender model

1. Install the tools once: `pip install bpy numpy` (needs Python 3.13). This is Blender without its window.
2. Open `tools/blender/ebbwalker_raider.py` and change a number, for example `SHIELD_A` (a shield colour) or `STRIDE` (step length).
3. Run `python tools/blender/ebbwalker_raider.py`, then open Godot. It picks up the new file by itself.

A colour made with `paint(r, g, b, "wood")` also says what the piece is made of. The kinds are cloth, leather, wood, hide, bone, rope, iron, hairy and stone. To change how a kind looks in the game, edit its line in `scripts/models/surfaces.gd` (pattern size, metal, bumps). To redraw the pictures, change `tools/make_surfaces.py` and run `python tools/make_surfaces.py`.

To add a wardrobe look, add a part to `tools/blender/heroes.py` with `s = part("head_<model_key>")` (or `outfit_`, `weapon_`), then an item with that `model_key` in the cosmetics catalog.

You can also open the `.glb` in the normal Blender (File, Import, glTF 2.0) to look at it. Changes made by hand there are lost the next time the script runs, so pick one way per model.

## Open questions

1. ~~**Devour pull:** real or only visual?~~ **Answered (Gabriel, 2026-12-20):** a very slow real pull that never interrupts casting. See V8.
2. **Answered (Gabriel, 2026-12-25): our own Blender models.** ~~Art direction later:~~ keep the chunky shapes-in-code look, or move to imported low-poly art (free CC0 packs, or commissioned) once the game is on the gaming PC? The model scripts can be swapped one character at a time.
3. **Tell strength:** the harpoon aim line is bright orange. Should Hard mode hide some tells (for example no aim line) to make it harder? \[Guess\]: no, same tells on both.
