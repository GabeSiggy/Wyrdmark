# Lessons and traps

Things that cost us time and aren't obvious from the code. Notes are from December 2026. If one no longer matches the code, trust the code and fix the note.

## Tests

- `bash tests/check.sh unit` is the quick part. The whole thing takes 15 to 20 minutes on a cloud machine.
- Five-player tests (`tests/coop_test.sh salt`, `salt2`, `run`) fail when anything else runs on the computer. Run them alone.
- A failing `coop-duo` has been a real bug before. In online tests, wait for something to happen, never for a number of seconds.
- `coop-boss` fails now and then on GitHub and nobody knows why. The test prints the reason.
- Don't edit scripts while the check runs. A new `class_name` is unknown until Godot has scanned the project (`--import`).
- Start a level by hand without `--autotest` on a fresh save and you land in character creation.
- `--autotest=fixes` needs `res://scenes/saltgrave_barrow.tscn`, or it hangs.
- Unit tests have no Settings and no Game. Keep pure rules free of them.
- A window without a screen is a square. For tests about panels, set the size to 1600 x 900 first.
- The test bot in starting gear dies a lot: Brannoc beat the Knight and Stormcaller every time. A person dodges better. Balance is the owner's choice.

## Online play

- The host runs the world: enemies, bosses, loot. Each player's own game runs their own character. Rules: `specs/online-coop/spec.md`.
- Group `player` is only you. Group `party` is everyone. Bosses must use the party.
- New bosses and objects register with `Net.things.register(self, kind)`.
- Anything sent many times a second goes only to `Net._peers_here(path)`, never by a plain `.rpc()`. Otherwise messages pile up at a friend who is still loading.
- Messages about a level carry `Net.visit()`. Without it, restarting a dungeon deleted a friend's bosses.
- To find loading bugs, make the host slower than the friend.
- Change levels only through `Game.change_level(path)`. Quit only through `Net.quit_game()`.
- Buttons in windows must not keep keyboard focus, or Space presses them again. Use `GameWindow.button`.

## Combat and abilities

- Never look an ability up by its place on the bar. Use `slot_of(id)` or `slot_of_kind(kind)`.
- The `pool` lists in `data/classes/*.tres` may only grow at the end. Build codes store positions. They hold at most 35 abilities per class.
- An ability whose size comes from class tuning must also tell `zone_of`, or its ground mark is wrong. Lasting zones go through `place_zone()`.
- A boss attack has no red shape only if it starts at his body, has a wind-up and has a cast bar. The list is `hidden_warnings` in each boss `.tres`.
- Ground warnings draw on top of effects. New effects need a lower priority.
- Sounds come from `tools/make_sounds.py`. Add new ones at the end, or older sounds change. The owner finds loud sounds annoying: swings are at -17 dB, hits at -14 dB, casts at -20 dB.
- Mouse pointer: hide and show it only through `MousePointer`.

## Models and materials

- Characters come from scripts in `tools/blender/`. Change the script, not the `.glb`.
- Every new character model needs `import_script/path="res://tools/shadow_twins.gd"` in its `.import` file. A unit test checks it.
- Run `tools/share_scans.py` on every new `.glb`. It once took a set from 745 MB to 14 MB, because models share the photo textures in `assets/scans/`.
- Keep `optimizer/enabled` false for idle movements, or feet slide.
- Blender hides what Godot shows. Check in Godot with `--autotest=studio`.
- Never give a solid shape the material "Hairy": it gets streaks.
- Hair is made of cards: flat ribbons with a painted picture of hairs. One ribbon per hair looks like wire. Light a beard as one round shape, and hide the scalp under a hair-coloured cap. Hair needs MSAA 4x.
- Clothes should hang, not hug. The owner disliked an hourglass Stormcaller.
- The owner likes: the Stormcaller's robe, the skies, the first five drowned enemies with seaweed and swollen blue-purple skin.
- A giant tree in the sky is also Valheim's look. Ours is a bare thorn tree with red ribbons.
- Avoid runes used by hate groups and six-pointed stars. Use our vow marks.
- Finished art drops in by file name: `specs/salt-court/art-slots.md`, `art/requests/screens.md`, `art/requests/hawmoor-entrances.md`, `assets/fx/hits/`, `assets/fx/ground/`, `assets/ui/abilities/`.

## Scenery and speed

- Scenery is drawn by `Sculpt`; a colour's alpha names the material. Looks are in `data/scenery/`.
- A shader that uses both TIME and discard makes every lamp redraw its shadows each frame. Use the global `scenery_time`.
- Never `duplicate()` a MultiMesh. The copy loses its places.
- Heavy work at loading goes to `WorkerThreadPool`.
- Count triangles and draw calls: `--autotest=perf --party=5` with a level scene. Times measured without a graphics card mean nothing.
- Path finding stopped after 4,096 floor pieces and enemies stood still in the big city. The limit is off now (`walk_map.gd`). Keep it off.
- `project.godot` has `limits/global_shader_variables/buffer_size` raised for the big city. Keep it.
- A new portal in Hawmoor needs an icon in `PORTAL_ICONS` (`runewick.gd`) and in `data/ui/icons.tres`, or the town crashes.
- The Salt Court level: `scripts/levels/salt_court.gd` builds on `prototypes/saltgrave_layouts/layout.gd` and `layout_mixes.gd`. So that prototype folder is live code. Don't delete it.

## Pictures and films without a graphics card

- Use `xvfb-run -a` and `--rendering-driver vulkan`. It is slow: 1 to 4 seconds per picture. The game may hang after saving, so stop it once the file is there.
- The simple renderer (`opengl3`) shows skin and dark leather too white. That is not a fault of the model.
- For films use `--write-movie` with `--fixed-fps`. Example: `tests/autotest_spender_video.gd` with `tests/spender_video.json`.
- A copy of the game for filming needs its assets and `.godot` folder, or every picture is grey.
- The repo is public. Use invented player names in pictures.

## Windows copies

- Godot 4.8 with its export templates. Preset "Windows Desktop", x86_64, `embed_pck=true`, unsigned. Leave out `tests/*`, `tools/*`, `docs/*`, `specs/*`. `export_presets.cfg` isn't in git, so make the preset again on a new computer.
- Steam add-on first: `bash tools/get_steam_addon.sh`. Put both `.dll` files next to the `.exe`. The add-on holds Valve's own file, so it must never go into this public repo.
- Keep `export/convert_text_resources_to_binary=false` in `project.godot`. With the default, the character screen was empty in the exported game.
- A copy is a bit over 500 MB. [`files/build.sh`](files/build.sh) shrinks some pictures for the export only, then puts the settings back. Its paths are from a cloud computer, so change them.
- Always start the exported game once with a fresh save. The tests passed once while the export was broken. `files/tour.gd.txt` and `files/city5.gd.txt` walk players through an exported game (rename them to `.gd`).
- Copies don't update themselves, and everyone needs the same one. The Party window (O) shows the version.
- With the test id 480, Steam invites only work while the friend's game is already open.

## Words the player sees

- Vow, not rune. Tally, not Rune Slate. Hawmoor, not Runewick. Corran, not Hrafnkel. Code and file names keep the old words so that old saves load. A unit test looks for the old words in shown text.
- Two specs still use the old words: `saltgrave-barrow` and `wispmire-hollow`.

## Small things left undone

- The Mark Stone stands at Old Saltgrave Barrow. Move it to the bell when the city has Marks.
- "Grounded" is both a combo and a peat effect in Wispmire. Rename one.
- Raise Thrall is only seen by its caster online.
- The 3 old bosses, the Raider and the raid captain still look Norse. New names agreed: Ebbwalker Wrecker and Ebbwalker Reeve.
- Townsfolk: Cathal's wrist mark is hard to see. No blinking on anyone yet.
- Turn on Godot's error for untyped code (about 110 small edits). Do it when no pull requests are open.
