# Wyrdmark development handoff • 28 December 2026

Repository [GabeSiggy/Wyrdmark](https://github.com/GabeSiggy/Wyrdmark). ChatGPT owns code and art. The last instruction was to preserve progress and transfer it, **no merge to main**. Do not use the earlier instruction to merge trees as authorization. Work in chatgpt/ branches, never commit directly on main. Keep PRs topic-specific. Do not force push, reset the preview, or overwrite Forge drafts.

## Start here

The current branch is **chatgpt/marsh-parallax**. The exact playable code snapshot is [7d70651c803d18dd1a0cac08d8bb05db5597a952](https://github.com/GabeSiggy/Wyrdmark/commit/7d70651c803d18dd1a0cac08d8bb05db5597a952). The following documentation commit adds this file and captures. Use git rev-parse HEAD for the branch tip. This branch is based on **1d0812f** with merge base **aceb875** against main. It is not the local combined playtest. Main last verified at **5c8e951d0c3aa268dec3b1e25f6734b70e472b2b**.

On a new machine, use a new folder. On the original machine, first inspect git worktree list, git status -sb -uall and git diff --cached in the relevant checkout. Do not operate on the parent downloads folder as if it were the Git repository.

~~~sh
git clone --branch chatgpt/marsh-parallax https://github.com/GabeSiggy/Wyrdmark.git Wyrdmark-transfer
cd Wyrdmark-transfer
git fetch origin
git status -sb
git log -2 --oneline
git show origin/main:docs/handover/README.md
~~~

Follow the [main handover reading order](https://github.com/GabeSiggy/Wyrdmark/blob/5c8e951/docs/handover/README.md) on origin/main. The feature branch predates those files. Read AGENTS.md, CLAUDE.md, the handover status and design/code notes, docs/decisions.md and the feature specs. Check art/requests and art/feedback against actual PR state. Use Godot 4.8 stable, Forward+, Windows x64 for the verified workflow. Godot below means the 4.8 console executable on PATH. Use Git Bash for the suite. Give each worktree its own LOGS folder and avoid concurrent co-op runs on the same ports.

~~~sh
godot --headless --path . --import
godot --path .
GODOT="$(command -v godot)" LOGS="$PWD/../transfer-checks" bash tests/check.sh unit hub scenery-runewick sleeper coop-exit coop-slow
~~~

Run bash tests/check.sh with no filters for the full suite after integration. Do not change a worktree during its suite. Test in a separate Godot user profile. The local shortcuts use override.cfg files to isolate saves, which GitHub does not supply.

## Branch map at transfer

| PR | Branch and verified tip | What it contains |
|---|---|---|
| [94](https://github.com/GabeSiggy/Wyrdmark/pull/94) draft | chatgpt/hawmoor-entrances 41e438f | Drowned Bell, ferry, materials and winding west pass. Earlier ferry location is obsolete. |
| [99](https://github.com/GabeSiggy/Wyrdmark/pull/99) draft | chatgpt/ez-tree-hawmoor 803e4f0 | Initial EZ Tree work on 94. |
| [100](https://github.com/GabeSiggy/Wyrdmark/pull/100) draft | chatgpt/wispmire-quay 1d0812f | Built on 99. South quay ferry, distant marsh, compass and barriers. Parent of this handoff. |
| [101](https://github.com/GabeSiggy/Wyrdmark/pull/101) | chatgpt/world-trees f461db7 | Clean main-based tree rollout across common builders, no portal relocation. |
| [96](https://github.com/GabeSiggy/Wyrdmark/pull/96) | chatgpt/creative-workshop 63b9dc2 | Forge including the world-trees branch, Glassmere, pass, meadow and hub. |
| [98](https://github.com/GabeSiggy/Wyrdmark/pull/98) | chatgpt/action-combat 2ebd394 | Main-based reticle combat, held left-click sequences. Start the new classes here. |

The active branch already contains 94 → 99 → 100 plus the relevant tree files from 101, incorporated selectively. It does not include all of newer main, Forge or action combat. Never stack the same tree changes twice. Automatic approval review rejected a broad conflict-resolution commit which would have included unrelated effects, UI and handover files. That merge was aborted. Only the relevant files were brought over. A future integration must reconcile the shared tree meshes, tools/trees, scripts/scenery/hawmoor_trees.gd, runewick_scenery.gd and sculpt.gd. Keep the marsh helper, batching and correct compass markers. Review branch ancestry before merging anything, including 96 which carries 101.

## What works and what was checked

- Salt Court is west past the workshop, through the wall, towards the sleeping whale. Seven path sections have ground and clearance tests. The Drowned Bell retains a 3 × 6 m stair opening and 3 m depth. Wispmire is on the eastern jetty of the **south quay** with the town side clean. The old pond is gone. The two gates have Normal and three escalating visual layers at Marks 1, 4 and 7. Both are still Normal in regular play. Red preview images used a forced Mark. A working difficulty switch for these destinations is outstanding.
- EZ Tree 1.1.0 and Three.js 0.188.0 are offline tools. Eight meshes, no trunk twist, scanned bark and moving foliage. Ordinary trees and shared Forge pieces use new geometry. The Oathtree keeps the authored shrine, mark and lantern supports under a new crown. No claim that every custom root, prop or authored landmark has been converted. See [recipe](../../tools/trees/README.md).
- The far bank is about 180 m from the quay. Three transparent 4096 × 1024 strips at world Z 202, 219 and 236 supply real lateral parallax. Shore, reeds, lamps, particles, mist and water remain independent. Distant whale geometry is lighter only in the hub. Repeated scans with matching mesh, dye and distance group are batched. This changes shared Sculpt.commit, so test other maps.
- [Quay](visuals/bank-boat.jpg) · [Offset view](visuals/bank-side.jpg) · [Oathtree](visuals/pass-oath.jpg). These Godot captures came from development passes before the final shoreline and batching tweaks. Labels hidden. No final FPS or GPU memory benchmark.
- Combined hub checks fell from 5,723,583 triangles and 494 counted mesh instances to **2,376,561 and 208** against 2,500,000 and 240. Multiple changes contributed. The test counts MultiMesh triangles but excludes MultiMesh nodes from its ordinary mesh count. These numbers are not draw calls.
- Final branch code passed scenery-runewick, hub and coop-exit together (parallax16), plus 2,430 unit checks (handoff17). The separate coop-slow retry also passed (handoff17). Earlier mixed-revision run treefull9 failed scenery-runewick, coop-exit and coop-slow. Imports and source changes overlapped co-op. Do not count that run as green. **The full suite has not been repeated on the final parallax tip.**
- Main-based tree run alltrees12 reported ALL PASSED, 108 checks/jobs including 2,436 unit assertions. The distant wood mesh was simplified during the run. Separate canopy13 passed hub and scenery checks for town, yard, bog, camp, moor and Hollow. Forge isolated verification passed Glassmere, blank, pass, reload, material swap, favorites, hotbar, prefab, path, biome, weather and walk. The combined preview passed unit, hub and marks before the new parallax work.

## Exact continuation queue

1. **Two playable classes were requested before the handoff. No class code or class assets have been added.** The owner asked for working first passes, with all assumptions written down for review. Read the action-combat branch and create an isolated worktree as below. Keep draft decisions in a spec before implementation. Do not alter the user's original playtest index.

   ~~~sh
   git worktree add -b chatgpt/card-healer ../card-healer origin/chatgpt/action-combat
   cd ../card-healer
   git grep -n 'ClassData.IDS' -- scripts tests
   ~~~

   The first concept is a cleric/hex or tarot healer-controller, with visible blessings, curses and card effects. The other is a ghost corsair, agile like a rogue, readable at mid and long range. Proposed starting assumptions, not owner approvals: a predictable rotating card hand, ally support with solo self-healing, and a spectral pistol with a repositioning shot. Keep hold-left-click low-damage action combos, no tab targeting. Give each a distinct resource, clear cooldowns, a usable starter kit, icons and a temporary recognizable silhouette. Record every placeholder. Inspect scripts/combat/class_data.gd, class_combat.gd, data/classes/*.tres, data/abilities, ClassModel, creation UI, class stones, class-specific saves, remote appearance and bots. Follow the existing 12 active and two passive slot schema. Test creation, selection, reload, held attack, aim, healing/control, range, death, respawn, HUD, training yard and co-op. Deliver each via a separate PR. Avoid concurrent edits to the class registry.
2. **Protect Glassmere construction.** On a fresh worktree of origin/chatgpt/creative-workshop, run Launch Glassmere Forge.cmd on Windows or the command below. Use --verify-forge only for an isolated check. Existing map IDs and palette names must stay stable. Tab opens the library, All scenery shows the full set, Space rises, Q descends, F5 walks. Save copy before building. The starter is editable, not a finished playable dungeon.

   ~~~sh
   godot --path . --windowed --resolution 1440x810 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere
   ~~~
3. **Senan the Drainwarden, first key boss.** Rework the full encounter presentation including model, key, readable windup at feet, wet and dry halves, wheels, plates, flood state, hit effects and camera. Read specs/salt-court/{layout,new-bosses,art-slots}.md, boss-rooms.png, art/salt-court-trial/senan-review.md, scripts/dungeon/salt_court/{senan_room,sluice_half}.gd, scripts/bosses/salt_court/senan.gd and data/dungeons/salt_court/bosses/senan.tres. Start with godot --path . res://scenes/salt_court_trial.tscn -- --room=senan.

   [Current](visuals/sluice-1.0.jpg) · [2×](visuals/sluice-2.0.jpg) · [2.5×](visuals/sluice-2.5.jpg) · [1.3× floor and 2× height](visuals/sluice-1.3.jpg) · [Raised gallery](visuals/sluice-high.jpg). These are paused visual experiments. No new platforms, collision, wheels or scale changes were installed in gameplay. The 9 m boss stayed fixed. At 2.5× he recedes in haze. Current room 44 × 36 × 18 m. The suggested compromise gives 57.2 × 46.8 × 36 m. No scaling choice has been approved. The full dungeon is also under consideration. Current plate-to-wheel interaction centers are about 15.87 m apart. At speed 6.5 m/s the unobstructed runs take about 2.44, 4.88 and 6.10 s at 1×, 2× and 2.5×. Key range 12 m and windup 2.2 s. Do not blindly scale combat timings, controls or player sizes. Prototype high ground and additional machinery, distinguish decorative wheels from the two controls, and test flood safety, cheese spots, plate clues and melee access.

   **Open visual defect:** the owner flagged diagonal tiled squares on the wall behind the gallery. In senan_room.gd, the side wall passes 1 if side > 0.0 else 1. Check that face bit against way.cross(Vector3.UP) in prototypes/saltgrave_layouts/layout_kit.gd. One side may expose the backing box. Verify both walls before changing the global shader. Try offset stone courses, variation at different scales, damp streaks and a mineral waterline. Compare the same camera angle and run salt-senan, salt-senan-three and co-op.
4. **Hawmoor redesign study only.** Use the owner's cottage-square reference: low white blossoms and broad boughs framing the view, mossy roots around a candlelit hollow, hanging ribbons and small lamps, a noticeboard with bench to the left, curved wet cobbles and warm thatched cottages. Keep the existing skies, aurora, west whale sightline, clean dock and distant lights. Protect stations, spawns, camera clearances and Forge work. Glassmere is back right with distant amber forest, a restrained tree-shaped entrance and frozen leaves. Wind and fire ideas are exploratory. Cairnmoor is unresolved.
5. **Texture and terrain research.** A first inventory on the feature workspace found 337 loose PNG/JPEG images, 200 in Godot import mode 2 and 137 in mode 0, no byte-identical matches among those checked. The three Hawmoor 4096² PBR sets use lossless mode without mipmaps. The new bank strips also need review. Audit GLB and imported resources separately. Measure VRAM with identical cameras. Trial mipmaps, desktop block compression, smaller packed ORM maps, shared detail normals and trim sheets on a separate branch. Check normal quality, foliage alpha coverage and seams before switching. No compression settings were changed.

   The owner wants [Infinigen](https://github.com/princeton-vl/infinigen) evaluated **game-wide** instead of World Machine. No installation or integration yet. WSL was absent on the original PC. Verify the current terrain support matrix, dependencies, asset provenance and licensing before installation. Pilot a metre-calibrated terrain tile with decimation, normal baking, separate collision and authored play lanes. Extend to cliffs, rocks, ground cover and landscape materials. Keep EZ Tree for trees. Use self-created or verified CC0 art, no ripped content.

## Art direction and decisions

Grounded, semi-realistic dark Celtic fairy tale. High-end PC target. Keep scale and richly layered atmospheres, avoid Viking clichés, neon borders, toy proportions and repeated square tiling. Vary boss scale where the encounter calls for it. The Drowned Bell and Last Ferry are selected. Ability icons should mix realistic materials, gilded slate and stained glass according to the ability. Use subtle usage shapes. The owner wants real Godot screenshots at milestones, full-size links and short videos for motion. Clearly label mockups. Avoid repeating old screenshots as current progress.

## What GitHub does not transfer

- **No local files are needed to open the committed feature scene** beyond a compatible engine and the checkout. Rebuilding the trees needs the documented Node packages. Blender is needed for source asset generation. No credentials are in this transfer. A new account needs its own authorized GitHub connection.
- Original Windows workspace has ten sibling worktrees. ferry-studio is this branch, tree-studio is 101, creative-studio is 96, action-studio is 98, Wyrdmark-main is main. The preview worktree wyrdmark-preview is local chatgpt/local-glassmere-playtest at 2ebd394 with 75 staged paths. Each matched the corresponding file on 1d0812f when checked. It predates the parallax changes. It is not a new unique commit. To recreate on a clean clone, start from 2ebd394 and apply the binary diff aceb875..1d0812f only after git apply --check in a fresh worktree. Compare the index and run the preview tests. Never apply that patch again on the original preview.
- Two untracked override.cfg files isolate local user directories. Preserve them in creative-studio and wyrdmark-preview. Transfer **%APPDATA%/WyrdmarkWorkshop/creative/** privately for the user's Glassmere drafts, saved copies, assemblies, favorites and other work. Back up **%APPDATA%/WyrdmarkPlaytest/** separately for test characters. Keep normal game saves private too. Do not commit these folders.
- The local Wyrdmark Start folder contains launch shortcuts, START HERE.txt, Gallery.html, Screenshots, a video, Future classes.md and a preliminary Texture-inventory.csv. Shortcuts refer to local paths. The two class ideas are transcribed above. The workspace root contains original 4K captures, benchmark logs and west-camera-7/autotest_sizing.gd. The latter is included as [non-runtime reference code](senan-study.md). The previous chat and the owner's reference attachments will not follow the new account. Transfer the reference images privately if needed.
- bell-studio contains two untracked earlier variants of assets/models/hawmoor/gate_saltgrave.glb and tools/blender/gate_saltgrave.py. They differ from the delivered files. They were preserved locally, not copied over the newer versions. Other checked worktrees were clean apart from the items described above. Keep .godot caches, temporary patches, logs, machine configs, credentials and personal saves out of Git.
