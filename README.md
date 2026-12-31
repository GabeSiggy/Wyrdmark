# Wyrdmark

A small-group MMO-style game made with Godot, set in a dark Celtic fairy tale where swearing vows is the core magic.
This repo holds both the **specs** (what the game should be) and the **game** (the Godot project).

**Working on the game?** Start with [`docs/handover/README.md`](docs/handover/README.md).

Right now it contains a playable prototype:

- **All three v1 classes:**
  - **Stormcaller** (DPS): soak enemies with water, then lightning arcs to them.
  - **Barrow Knight** (tank): getting hit builds Grit; spend it to heal. Big two-handed swings and lifesteal.
  - **Ogham Seer** (healer): aim sling stones that heal allies and hurt enemies, and raise standing stones that pulse.
- **A Bog Yard** test room for dungeon 2 (Wispmire Hollow): fog that limits targeting, peat that stops lightning from arcing, and Mire Grip. Enter it from the green portal on the east side of the Training Yard.
- **A Training Yard** with training dummies, sparring dummies that hit back, a sparring partner who needs healing, a tide pool, a **Group Drill** stone that adds stand-in party members so you can practise tanking or healing, and a damage and healing meter.
- **Hawmoor**, the hub town where you start: shops, the workshop, damage dummies and portals to everything.
- **Cairnmoor**, a small open zone where events start on their own and rain squalls Soak anyone in the open.
- **Saltgrave Barrow**, the whole v1 dungeon, with a first pass of scenery: trash packs, the rising tide, the Stonecircle event, all three bosses (Brannoc, Morrigh, Corran), feats, Wyrd luck and loot rolls. Solo or online co-op, Normal or a Mark (difficulty tiers 1 to 10 with a par timer and weekly affixes; pick one at the Mark Stone next to the red portal).

- **Wispmire Hollow**, the second dungeon, for 1 to 5 players: a foggy bog with nine kinds of enemy, the Lost Wake event and three bosses (Old Lanthorn, Fiachra and Síofra). Use the ferry in Hawmoor.

Places have a first pass of semi-realistic scenery, made with free photo scans (`specs/environment-art/spec.md`). Characters and enemies are still simple shapes; the goal now is to see if the combat and the dungeon feel fun.

---

## How to run it (first time)

You only need to do steps 1 to 3 once.

1. **Install Godot 4.8.** Go to <https://godotengine.org/download/windows/> and download **Godot Engine 4.8** (the normal version, not the ".NET" one). It is a zip with a single program inside. Unzip it anywhere, for example `C:\Godot`. There is no installer; you just run the `.exe`.
2. **Get this repo onto your PC.** The easiest way is GitHub Desktop (<https://desktop.github.com/>): sign in, choose *File > Clone repository*, pick `GabeSiggy/Wyrdmark`, and choose a folder. Then switch to the branch of the pull request you want to try (top bar, *Current branch*). Without GitHub Desktop: on the GitHub page click the green **Code** button, then **Download ZIP**, and unzip it.
3. **Open the project in Godot.** Start Godot. In the Project Manager click **Import**, browse to the repo folder, select the file `project.godot`, and click **Import** (or *Import & Edit*). The first open takes a minute while Godot prepares files.
4. **Play.** Press **F5** (or the ▶ play button at the top right). The first time, you make a character. After that the game starts on a list of your characters: pick one and press **Play**. You arrive on the quay of **Hawmoor**, the harbour hub town. Walk north (W) through Oathtree Green to the **Crossings**. The great bell at the end of the street is the way into the **Salt Court**, the drowned city: press **E** at its steps and pick where to start. The older, straight dungeon, **Old Saltgrave Barrow**, has a portal to the right, past the pond. It has the loot and the difficulty levels for now: press **E** at the black stone beside it to pick how hard it is. When you clear the dungeon, its exit portal brings you back to Hawmoor. The boat on the pond leads to **Wispmire Hollow**, and the sandy portal on the left to **Cairnmoor**, a small open zone with events that start on their own (spec: `specs/cairnmoor/spec.md`).
5. **Look around town.** East is **Market Row** (buy materials and recipes, sell spare gear for gold). West is the **Enchanter's Workshop** (salvage gear, learn recipes, enchant gear). North-west is the **Dummy Yard**: hit the dummies and watch the big meter board; press **E** at the board for a 60 second damage trial. The **Weekly Board** stands by the great stone. Windows close with **Esc** or by walking away.
6. **Make another character.** Press **Esc**, click **Change character**, then **New character**. Each character has their own name, look, class, gear and gold. To only try a class for a moment, use the three glowing **class stones** north-east of Oathtree Green: walk up to one and press **E**. That changes the class of the character you are playing.
7. **Practise.** The **Training Yard** portal (left of the street, before the Crossings) leads to dummies, a sparring partner and the tutorial. Its **Return to Hawmoor** portal takes you back.

To stop the game, close its window or press **F8** in the editor.

**If it runs slowly on the laptop:** first press **Esc** in the game and untick **Extra scenery**. If that isn't enough, in Godot go to *Project > Project Settings > Rendering > Renderer*, set *Rendering Method* to **gl_compatibility**, save, and restart Godot.

## Controls

| Key | What it does |
| --- | --- |
| W A S D | Move (A and D step sideways) |
| Space | Jump |
| Hold right mouse | Look around; your character turns with the camera |
| Hold left mouse | Free look: turn the camera around you without turning your character. It slowly drifts back behind you while you walk (change this in Esc > Camera) |
| Hold left + right mouse | Run forward; move the mouse to steer. A and D still step sideways, S cancels it |
| V | Action camera: the mouse always steers, aim with the centre reticle. The view is low, close and over the shoulder (turn that off in Esc > Camera) |
| Mouse wheel | Zoom |
| Tab | Next enemy in front of you |
| Left click | Lock onto what you click (or what's under the crosshair in action camera) |
| Y | Switch targeting: "locked target first" (default) or "crosshair first" |
| Esc | Clear target / leave action camera. With nothing to clear, opens the **menu**: **Exit to hub** (back to Hawmoor), **Change character**, settings, sound volume, key rebinding, UI scale, controller, colour-blind telegraphs and the tutorial |
| C | Rest: sit down to eat and drink. Out of combat only; moving or getting hit stands you up |
| B | Open your bag (boss loot is saved here) |
| P | Open your **abilities**: click a key, then click what goes on it. Also 3 saved builds and build codes |
| Right-click a bar button | Open the same screen with that key already picked |
| J | Open your **recipe book**: every bargain you have discovered |
| | **Stormcaller keys, default loadout** (other classes below; press P to change them) |
| 1 | **Drench**: water, makes the target Soaked, swears a Tide vow |
| 2 | **Lightning Bolt**: 2s cast; each Soaked enemy near the target has a 50% chance to take an arc (up to 2); swears Spark |
| 3 | **Static Arc**: instant, works while moving; swears Spark |
| 4 | **Tidal Surge**: cone in front of you; Soaks everything hit; swears Tide; breaks Ward Glyphs |
| 5 | **Hammerfall**: spends your Tally on one huge blow; you have to stand next to the enemy |
| 6 | **Call the Thunderhead**: spends your Tally from range (see below) |
| Q | **Maelstrom**: for 12s all lightning arcs to every Soaked enemy near the target |
| R | **Thunderclap**: interrupt (works mid-cast) |
| Shift | **Riptide**: dash; the water trail Soaks enemies |
| T | **Tide Barrier**: shield |
| F | **Rain Ward**: take 30% less damage, heal while standing still |
| G | **Downpour**: rain where the crosshair points; keeps enemies inside Soaked for 10s; swears Tide |
| (passives) | **Static**: arcs build Static; at 10 your next Lightning Bolt is instant and hits twice. **Gale Runner**: cast Lightning Bolt while moving (50% slower) |
| E | Use (portals, Oathstone, oath bench) |
| H | Show or hide the controls panel |
| O | Party panel: host or join friends (see "Play with friends") |

**Change any key:** press Esc (twice if you have a target), open the **Controls** tab, click the key next to an action and press the new one. If another action used that key, the two swap. **Reset controls** puts the defaults back.

**Controller:** plug in an Xbox-style pad and play. Left stick moves, right stick looks, A jumps, X Y RB LB RT LT are bar slots 1 to 6, clicking the left stick is your ultimate (Q), D-pad up interrupts, D-pad right and left are your guards (T and F), B dashes, D-pad down interacts, R3 targets, Back rests, Start opens the menu. The role ability (G) and the bag have no button to start with; pick one in the menu's Controls tab. To change abilities, open the menu and choose **Abilities**: D-pad moves, A picks, X empties a key, B goes back.

**Tutorial:** the first time you enter the Training Yard a short tutorial (about 5 minutes) walks you through moving, targeting, your rotation, dodging, interrupting and resting. Skip or restart it from Esc > Tutorial.

### Barrow Knight keys

| Key | What it does |
| --- | --- |
| 1 | **Barrow Cleave**: hits up to 3 enemies in front of you, +10 Grit, swears Grave; breaks Ward Glyphs |
| 2 | **Leeching Strike**: hit and heal for half the damage; swears Blood |
| 3 | **Marrow Rend**: the target bleeds for 12s and takes 5% more damage from everyone meanwhile; swears Bone |
| 4 | **Rot Field**: cursed ground where the crosshair points; each enemy inside gives Grit |
| 5 | **Grave Volley**: spends your Tally from up to 30m away |
| 6 | **Barrow Verdict**: spends your Tally (see below) |
| Q | **Crown of the Barrow King**: for 15s, +20% health and every Verdict counts as a full Triad |
| R | **Hollow Bash**: interrupt |
| Shift | **Barrow Chains**: drag an enemy to you (bosses drag you to them instead) |
| T | **Death's Toll**: costs 40 Grit; heals you for a quarter of the damage you took in the last 5s (at least 8% of your health) |
| F | **Bone Wall**: take 30% less damage for 8s |
| G | **Grave Call**: taunt |
| (passives) | **Bone Armor**: each Bone vow you spend gives 3% damage reduction (up to 5 stacks). **Chill of the Mound**: enemies near you move 20% slower |
| (Q option) | **Unquiet Rest**: put it on Q instead of the Crown for safety. Once every 3 minutes, a killing blow turns you into a shade for 6s instead. Get healed above 30% before it ends or you die |

**Grit** (red bar) fills when you get hit: 1 Grit per 1% of your health lost. It drains out of combat. **Verdict** reads the Tally: Grave = a heavy hit, Bone = a shield, Blood = a heal. 3 Grave hits everything in front of you, 3 Bone adds 20% damage reduction, 3 Blood heals again over 6s, and one of each refunds 20 Grit.

### Ogham Seer keys

| Key | What it does |
| --- | --- |
| 1 | **Pebble Shot** (aimed): a sling stone straight ahead. It heals the first ally it hits (swears Birch), or hurts the first enemy and heals you a little (swears Hawthorn). Uses 1 Pebble |
| 2 | **Dust Scatter** (aimed cone): heals allies and hurts enemies in front; swears Rowan. Uses 1 Dust |
| 3 | **Seed Pebble** (aimed): a seed in the first ally it hits (or you) that blooms after 4s for a big heal; swears Birch |
| 4 | **Grind**: turn 2 Pebbles into 1 Dust |
| 5 | **Thornquake**: spends your Tally on a stomp; hurts enemies close to you, and Birch and Rowan vows help friends close to you |
| 6 | **Raise Ogham Stone**: spends your Tally; plants a stone where the crosshair points (up to 2) |
| Q | **Grove Circle**: a ring that heals everyone inside for 8s |
| R | **Stone's Silence**: aimed interrupt |
| Shift | **Willow Step**: dash; your next Pebble is free |
| T | **Barkskin Ward**: take 40% less damage for 8s |
| F | **Rowan Ward**: shield the ally in front of you, or yourself |
| G | **Return from the Mound**: bring a fallen ally back (once per fight) |
| (passives) | **Ley Line**: two of your stones within 25m are joined by a line that heals allies and hurts enemies on it. **Deep Pouch**: hold 12 Pebbles and 4 Dust |

**Stone Pouch:** without Deep Pouch you hold up to 8 Pebbles (one regrows every 1.5s) and 3 Dust. **Sap** (green bar) pays for stones and shields. **Living Stone** (passive): 30% of the damage you deal heals the ally with the lowest health, which is you when you play alone. A stone pulses every 2s: each Birch heals, each Rowan cuts damage taken by 5%, each Hawthorn hurts enemies. 3 Birch also removes a harmful effect each pulse, 3 Rowan stops knockbacks (handy against Saltgrave's waves), 3 Hawthorn roots nearby enemies, and one of each makes the stone last 18s.

**Targeting.** Targeted spells (Drench, Lightning Bolt, Thunderclap) hit your locked target. If nothing is locked, they hit whatever is under the crosshair. Aimed spells (Tidal Surge) go where you face, and using one turns the action camera on while it casts and for a second after, then gives you the mouse back.

**Pulling.** Walking within 14m of an enemy, or hitting one, pulls its whole pack. A nearby pack that is facing your fight (an enemy in that fight is within 12m and in front of it) joins in too. So pull packs back toward where you came from, or drag a fight to the next pack on purpose to chain-pull.

**Boss arenas.** When a boss engages, a see-through wall of vow marks seals the arena until the boss dies or you die.

**Spell queue.** Press your next spell in the last half second of a cast or global cooldown and it fires the moment it can.

**The Tally.** Your builders swear vows onto 3 slots (shown above the action bar). Call the Thunderhead (6) reads them in order: each Spark calls a sky strike that can arc to Soaked enemies near the target; each Tide spreads Soaked around the target. A full Tally also gives a bonus: **3 Sparks = Thunderstorm** (hits every Soaked enemy), **3 Tides = Whirlpool** (pulls enemies together), **a mix = Electrified Water** (a shocking puddle).

**Abilities and builds.** Press **P**, or right-click a button on your action bar. On the left is your bar: click the key you want to change. On the right is every ability your class has: click one and it goes on that key and is saved. **Any ability can go on any key.** If it was already on another key, the two swap. You can also drag, or point at an ability and press the key you want it on. Right-click a key to empty it. A build needs at least one **builder** (swears vows) and one **spender** (uses them), and can hold only one Ultimate. Leaving out your interrupt, movement or guard only gives a warning. Point at anything to read what it does, or search for words like "pull" or "stun". Icons: the outline is what it does (circle builder, hexagon spender, shield guard) and the colour is its school (yellow lightning, blue water). You can't change your loadout in combat or inside a locked boss arena. **Copy build code** puts a short code like `WM1-SC-12B4356789A0-CD-C` on your clipboard for a friend; they paste it in the box and click **Load code**.

**Swearing vows.** Bosses drop vow stones. In Hawmoor or the Training Yard, press **E** at the **oath bench**. Pick a gear piece from your bag and a vow stone. One vow just adds its stat. A second vow makes a **bargain** with the first, something new, but you won't know what until you try: undiscovered results show as **???**. Each pair can roll 5 outcomes (Plain 60%, Twisted 30%, Overcharged 6%, Blessed 3%, Mythic 1%). Every outcome you roll goes into your recipe book (**J**) for all your characters. A piece with a bargain is maxed until you **break the vow** with Oathbreaker's Salt, which clears it. Vows don't change your combat numbers yet; that comes with the stat system.

**Admin panel:** press **F1** (or Esc, then "Admin panel") for every testing action in one window: free fly, god mode, no cooldowns, instant kill, test gear, class, go to / reset / kill any boss, and travel. Using it turns off the timed goals for that run.

## Gear and the week

**Gear score.** You start in a White starter set (item level 95). Press **B**: the top of the bag lists what you wear and your gear score (the average item level). Click any gear line in the bag to wear it. A green "▲ +5" means it beats what you wear. A higher gear score gives you more health and damage right away.

**Weekly Board.** In Hawmoor or the Training Yard, walk to the board and press **E**. It shows this week's 3 goals (each pays materials and a bit of Wyrd luck), how many clears you have toward the **Wyrd Cache**, and your gear track. The cache opens after the weekly reset (Tuesday 00:00 UTC): 1, 3 and 6 clears unlock 1, 2 and 3 choices, and you pick one. Choice 1 always fills your weakest slot. To test it now, press **F8** to jump a week.

## A quick tour of Saltgrave Barrow

1. **Wreckers' Cove**: two Ebbwalker packs on a beach. Pull them into the water so they get Soaked.
2. **Brannoc the Wreck-Warden**: dodge the red cone and circles; hide behind a Wreckage pile when he readies *Harpoon Volley*. Below 30% the cove floods and piles float away, so burn him.
3. **The Drowning Stair**: three packs; the water rises after each one. The side ledges stay dry.
4. **Hall of Standing Stones**: two packs, plus the optional Stonecircle: walk near the three stones on the left, watch which order they glow, then touch them in that order for Seer's Blessing.
5. **Morrigh the Vow-Eater**: when she casts *Devour*, make your last hit a small one (Drench, Static Arc). If your last hit was Call the Thunderhead she throws it back at you. Step on Hungry Glyphs for free vows before she eats them.
6. **The Unsworn Causeway**: a narrow path with waves every 12s that knock you into the water. Jump onto a driftwood log and the wave washes under you.
7. **Corran the Unsworn**: pick up the green Hunt's Vow (he takes +20% damage, but ghosts chase you; set it down in an empty grave to clear them; graves with hands steal it). When he stamps a *Binding Oath* on you, step onto any grave within 6s. In phase 2 stand on the raised stones before *Tidal Crown*. In phase 3 carry the gold Broken Vows to his Oathstone, press E and hold still to swear them again; when all 3 are mended he takes 50% more damage. Take longer than 75s and his vow is lost for good: he enrages and ever-bigger waves of ghosts come every 5s, so burn him fast. When he dies, an end screen shows your time, which feats you got or missed this run, and your loot. Esc closes it.

## Play with friends (online co-op, up to 5)

One of you **hosts**; up to four friends **join**. Everyone needs the same version of the game (the same branch).

1. **Host:** in Hawmoor or the Training Yard press **O** to open the Party panel, type your name, and click **Host**. The panel shows your address (for example `192.168.1.20`).
2. **Friends:** press **O**, type your name and the host's address in *Host address*, and click **Join**. Within a few seconds you appear next to each other and a small health list of the party shows on the left.
3. **Go in together:** the host walks into a dungeon portal and everyone goes in. Only the host (the party leader) can open a dungeon, use the boss buttons in the admin panel, or take the party home.
4. **Leave:** press **O** and click **Leave**. If the host leaves, everyone goes back to Hawmoor.

**On the same home network** the address in the host's panel just works. **Over the internet** the host's router must forward **UDP port 24680** to the host's PC, or all of you can install a free virtual LAN such as Tailscale or ZeroTier and use the address it gives the host. Steam needs none of this, see below. If Windows asks whether Godot may use the network, click **Allow**.

**Through Steam:** everyone opens Steam, signs in, then starts the game. The host presses **O** and clicks **Host with Steam**. Friends press **O** and click **Join** next to the host's name, or the host clicks **Invite**. You have to be Steam friends. If you start the game from Godot, run `bash tools/get_steam_addon.sh` once first (on Windows, in Git Bash). Until Wyrdmark has its own Steam page, Steam shows it as "Spacewar", which is Valve's sample game.

**Try it alone on one PC:** start two copies from a terminal in the repo folder:

```
godot --path . -- --host --name=Gabe
godot --path . -- --join=127.0.0.1 --name=Friend
```

What works in a party today, and what doesn't yet, is in `specs/online-coop/spec.md` ("Known gaps"). In short: fights, damage, heals, warnings, deaths, wipes, personal loot and boss objects (Hungry Glyphs, Hunt and Broken Vows, graves, the Stonecircle) all work for everyone.

## Where things are

| Folder | What's in it |
| --- | --- |
| `docs/` | The game vision, the SDD guide, the decision log, the ideas backlog and **`ASSUMPTIONS.md`** (every call made without you, to review) |
| `specs/` | Feature specs: classes and combat, gearing, Saltgrave Barrow, the hub town, and `prototype-v0` (what this build covers) |
| `scenes/` | The Godot scenes: `character_select.tscn` (the first scene), `runewick.tscn` (Hawmoor, the hub town), `training_yard.tscn` and `saltgrave_barrow.tscn` |
| `scripts/` | All the code, in typed GDScript, grouped by `combat`, `player`, `enemies`, `bosses`, `dungeon`, `ui`, `levels`, `core` |
| `data/` | **Tuning numbers.** Abilities, enemies, bosses, loot and scaling as `.tres` files. Change numbers here, not in code |
| `tests/` | Unit tests and self-playing test scripts |
| `tools/` | Small Python scripts that wrote the starting data files. `tools/blender/` makes 3D models, `make_surfaces.py` their surface pictures |

**Tuning without code:** in Godot's FileSystem panel open `data/abilities/stormcaller/lightning_bolt.tres` (or any other `.tres`), change a number in the Inspector, save, and play again. That's spec requirement C15 in action.

## Tests

From the repo folder, with Godot on your PATH. On Windows, use **Git Bash** (it comes with Git):

```
bash tests/check.sh
```

This runs everything in 2 to 3 minutes and ends with `ALL PASSED` or a list of what failed: the unit tests, the self-playing tests (they clear the dungeon with each class, try the hub, Cairnmoor, loadouts and more) and online co-op with a host and friends on one PC. GitHub runs the same checks on every pull request. Tests never touch your own save.

To run only some of them, add their names. The full list is at the top of `tests/check.sh`:

```
bash tests/check.sh unit
bash tests/check.sh dungeon hub
```

To **watch** a self-playing test, start it with a window:

```
godot --path . res://scenes/saltgrave_barrow.tscn -- --autotest=dungeon
```

Add `--mark=N` to any dungeon run to start at Mark N, and `--affixes=a,b` to force affixes whatever the week.

## How we work (Spec Driven Development)

1. Record intended behaviour and test cases in the relevant spec. Use small experiments to resolve open design questions.
2. Work through related tasks with focused checks and reviewable checkpoints. See [current decisions](docs/decisions.md) and [tool reuse](docs/tool-reuse.md).
3. Numbers live in `data/`, not in specs or code.
4. Anything decided without you is marked **[Guess]** in specs or logged in `docs/ASSUMPTIONS.md`, so you can confirm or change it.

See `CLAUDE.md` for the rules AI assistants follow in this repo, and `docs/sdd-guide.md` for the full guide. How the tools, checks and rules fit together is in `docs/engineering.md`.
