# Decision log

## Current direction • 2026-12-30

Gabe wants first-person action, classes with flexible build paths and viable solo and group play. A group should not need assigned tank, healer and damage slots. Large bosses can favour ranged attacks and abilities. Keep melee useful for adds and deliberate openings such as Senan kneeling after the drain reversal. Keep the gallery separate from campaign Senan. Preserve third-person support and comparison builds pending review.

These goals supersede conflicting early role quotas, target-lock assumptions and class or dungeon counts below. They describe design direction, not a claim that every system is migrated. Preserve data compatibility. Use [the shared workflow](../AGENTS.md) and [tool comparisons](tool-reuse.md). Keep existing work and drafts safe. Draft PRs target `chatgpt/sandbox`. No release or merge authorization is implied.

## Earlier decisions

Short notes on choices already made, so they aren't argued again. Newest at the bottom. Each one was confirmed by Gabriel in the project chat unless marked otherwise.

| Date | Decision |
| --- | --- |
| 2026-12-15 | Fellowship is the base game; other games (GW2, WoW Retail and Classic/Forever, AQW, AQ3D, Wizard101) add layers that get reworked into Wyrdmark's own versions. |
| 2026-12-15 | Class-based (WoW style) with optimal rotations, not Fellowship's pre-made heroes. One class per character to start. |
| 2026-12-15 | Runes (also called glyphs) replace Fellowship gems. WoW-style enchanting replaces Fellowship item set bonuses; set bonuses come from matching enchants. |
| 2026-12-15 | Max 2 runes per piece; carving a second fuses them and the piece is maxed until polished. Polishing is the only way to clear runes. Runes stay on gear in bags and bank. |
| 2026-12-15 | Rune fusions show a preview before carving, are hidden as ??? until discovered, then saved in a recipe book. Each pair has a fusion family and rolls an outcome tier. |
| 2026-12-15 | Personal loot per boss: gear 70%, materials 20%, both 10%. Rare best-in-slot enchant recipes use a group roll. Enchants and runes may boost the same stat. |
| 2026-12-15 | v1 = one dungeon scaling from 1 to 3 players, with mechanic changes by party size. Original world; rune carving is the core magic; Norse and Celtic flavour. |
| 2026-12-16 | Engine: Godot. Hardware: a weak laptop and a decent gaming PC. |
| 2026-12-16 | v1 classes: Barrow Knight (tank), Ogham Seer (healer), Stormcaller (DPS, lightning and water with Soaked chaining). |
| 2026-12-16 | Hybrid combat: tab target or reticle, abilities typed Targeted, Aimed, Ground or Self (ESO / Evoker style). |
| 2026-12-16 | Gear up to Blue can be shared with alts; rarity order White, Green, Blue, Purple, Orange, Cyan. |
| 2026-12-16 | Game name: Wyrdmark. The luck system is called Wyrd. Hard mode is in v1. Luck: feats give up to +10 points per run, every clear adds +0.05 points forever, only for super rare recipes not yet owned. |
| 2026-12-16 | Repo created: specs live in the repo as markdown next to the Godot project. First prototype: Stormcaller vs Drenched dummies, then as much of Saltgrave Barrow as possible. |
| 2026-12-17 | Controls: the character faces the camera and A/D strafe. Hrafnkel's Hunt ghosts spawn every 5s solo. Hard mode stays unlocked while testing. Repo specs are the source of truth. |
| 2026-12-17 | Targeted spells hit the locked target, aimed spells hit the crosshair. Spell queue like WoW. Slow out-of-combat regen plus a Rest button standing in for food until cooking. Default keys: R interrupt, Shift dash, T shield, F defensive, E interact; all keys should be rebindable later. |
| 2026-12-17 | Boss kill times (about 2.5 / 3 / 5 min solo) are targets for BiS gear; white gear is much slower, and feats need near-perfect play. Morrigh's Devour stays as is. Hrafnkel's Unwriting is a soft wipe with growing ghost waves. Deaths go back to a checkpoint, not a failed run. A simple bag keeps loot. |
| 2026-12-17 | Big numbers: 10,000 health at BiS, all health and damage ×10. Mana is a mix of rotation and gear check. Trash packs about 15 to 20s solo at BiS; chain-pulling should be possible but hard. Boss drops: 1 for 1 to 2 players, 2 for 3 players, small chance of one more. Salvaging waits for the enchanting work. |
| 2026-12-17 | Camera: WoW-style by default; aimed abilities force the action camera while they are used. Tab order and carve-order Thunderhead confirmed. Thunderclap knocks back trash only. Packs that see a nearby fight join it (social aggro; replaced 2026-12-27). Boss arenas lock once the fight starts. |
| 2026-12-17 | Stonecircle and Seer's Blessing survive a wipe. Testing keys disable Low Tide. Causeway waves stay annoying on purpose; debris and driftwood let players dodge them. End-of-run screen shows this run's feats and loot; a lifetime feats and collections screen comes later. |
| 2026-12-17 | Stonecircle: a second mistake ends it with no blessing. Each dungeon drops its own material that its enchants need, plus shared materials. Crit 10% for 150%. Ward Glyphs break only on aimed damage. |
| 2026-12-17 | Naming rule: there will be many classes and dungeons. Only a dungeon's own loot, materials and enchants are themed and named after it; shared systems, classes, abilities and materials use world-wide names. |
| 2026-12-17 | Lightning arcs TO Soaked enemies near the target (chance per arc), never onward from them. Enemies in the dungeon's water count as Soaked. Water douses fire: becoming Soaked removes Burning and other fire stacks, so fire builds struggle in watery dungeons. |
| 2026-12-17 | Design rule: dungeon environments favour some classes, elements and set bonuses and hinder others (example: Saltgrave's water helps lightning and shuts down fire). Consider this for every new class, set bonus and dungeon. |

| 2026-12-17 | Every class uses a Neverwinter-style loadout: a big ability pool, only some slotted at once. Abilities interact with clear combos, but none is make-or-break. Builds can lean melee, ranged or hybrid. 12 buttons plus 2 passives (picked from 6 per class) confirmed; keys Q and G are still guesses. |
| 2026-12-19 | Dungeon 2 is Wispmire Hollow (spec merged). Building starts now, before Saltgrave's hand playtest, one task at a time from WT1. |
| 2026-12-20 | Hard mode is replaced by a difficulty ladder: numbered Marks (Mark 1 = old Hard, up to Mark 10) with a par timer and weekly rotating affixes, like Mythic+ and Fellowship leagues. Gabriel asked for the lead-designer list ("swarm and handle all of the above"). Spec: `specs/mark-ladder/spec.md`; its numbers and names are still [Guess]. |
| 2026-12-21 | Class and spec identity: every class and every spec has its own reason to exist. Classes don't have to be equals or synergize. Party buffs are owned by a class, are not one-per-class, and may only help some classes (like WoW's Battle Shout for attack power users). Rules in `specs/class-identity/spec.md`. |
| 2026-12-24 | The action bar is two stacked rows (1 to 6 below; Q, R, T, F, G above). The movement ability is a small icon beside the bar instead of a full slot; Shift still uses it. |
| 2026-12-24 | The whole UI is smaller: the UI scale slider's 100% now draws at 80% of the old size, for everyone, old saves included. |
| 2026-12-25 | Several characters: the game starts on a character select screen, and the old single save becomes the first character. The class stones move from the Training Yard to Runewick. Spec: `specs/character-select/spec.md`. |
| 2026-12-25 | Any ability can go on any key (Gabriel: "Any ability can go into any slot"), picked on a screen between New World's and Fellowship's: click the key, then the ability. This replaces the fixed slot kinds (Core, Flex, Spender and so on) from 2026-12-17. Passives keep their own 2 slots. Spec: `specs/ability-screen/spec.md`. |
| 2026-12-25 | Saltgrave Barrow grows to its full size: two possible starting spots for each of solo or duo, trio or quad, and five. Parties go up to 5. Inspired by Brackenhide Hollow, Hullbreaker Isle and Maw of Souls. The skies are approved; mountains get more detail. |
| 2026-12-25 | Graphics move from low-poly to semi-realistic. The gaming PC is the target; the weak laptop no longer limits the scenery. The skies stay. |
| 2026-12-25 | Every class has 3 to 5 spenders, and at least one breaks the class's usual style. Gear that adds rune slots beyond 3 is a future idea, not built. Spec: `specs/spenders/spec.md`, idea: `docs/rune-slate-growth.md`. |
| 2026-12-25 | New characters start with two spenders: the everyday one on key 6 and the one that breaks the class's style on key 5 (Hammerfall, Grave Volley, Thornquake). The Knight may have a second interrupt through Dread Sentence. The spender names stay for now. Spec: `specs/spenders/spec.md` SP42. |
| 2026-12-26 | The game's identity is **The Hollow Courts**, a dark Celtic fairy tale, because testers said it felt a lot like Valheim. Runes become vows: the rules stay, but the word rune, the Norse letters and the Viking art go, starting with the hub town. The town's new name is **Hawmoor** (was Runewick). This replaces "Norse and Celtic flavour". Spec: `specs/hollow-courts/spec.md`; its other names are still [Guess]. |
| 2026-12-26 | Every player ability shows the ground it covers, as in SMITE. A boss attack gets a red shape only when it makes sense, so bosses have to be learned; cast bars stay. The attacks without a shape: Hullsmash, Unsworn Blade, and in Wispmire Crook Sweep and Name Burst. The look of spell hits is open: two versions (one flash, or each magic its own mark) are in the game to try. Spec: `specs/combat-look/spec.md`. |
| 2026-12-27 | A trial Barrow Knight with a balance scale (Grave against Blood; Bone was worked into Grave on Gabriel's word the same day) instead of three vow slots, switched on at a stone in the Training Yard. The normal Knight stays as it is until Gabriel has played the trial. Spec: `specs/balance-knight/spec.md`. |
| 2026-12-27 | The trial Knight's balance system stays as it is ("in a good spot"). Only the feel of building and spending is tuned: Grit comes mostly from the Knight's own attacks. |
| 2026-12-27 | Packs no longer join because they see another pack being pulled. They join only when a fight is close to them, or a patrol walks close to one. Enemies respect walls, floors, stones and trees: they need to see you to notice you and to hit you, and they stop chasing after a while. This replaces social aggro. Spec: `specs/saltgrave-barrow/spec.md` D58 to D61. |
| 2026-12-27 | ChatGPT (Codex) takes over the whole project from Claude, code included. Art comes first. Start page: `docs/handover/README.md`. |
| 2026-12-27 | The three shared vow slots should leave every class and be kept for a future class about vows. Each class gets its own way to build power: water and lightning charges on enemies (Stormcaller), saplings and things you build and break (Seer), Blood and Grave (Knight). There is no minimum to spend. The details are open. Direction: `specs/class-mechanics/spec.md`. |
| 2026-12-27 | Being considered, not decided: action combat for everything, so every ability is aimed. |
| 2026-12-27 | The version with the sunken city (the Salt Court) is the baseline of the game from now on. |

2026-12-28 • Gabriel wants new work that passes checks in the dungeon sandbox so it can be tested while building. Keep main separate.

2026-12-28 • Gabriel chose A, the Lockkeeper, for Senan. Preserve the huge key and have him lift it over the rail. See specs/lockkeeper/spec.md for temporary measurements and trial limits.

2026-12-28 • Keep both attacks. Senan must clear the gallery guard and sweep left to right above the walkway as well as performing the overhead strike. Ask about ambiguous changes to attack intent before implementing them.

2026-12-28 • The key turns sideways when Senan slices. The overhead slam retains its upright teeth.

2026-12-28 • For the Lockkeeper trial Gabriel chose cursed ruins with faintly luminous veins, huge cracks and seaweed. [Guess] Sea-green light, paired outfalls, tide marks and barnacles. Attack fluidity still needs review.

2026-12-28 • LK8. Gabriel wants the outfalls pouring, mist at the surface and less repetitive pillars. [Guess] Pressure follows the flooded side. The dry bank keeps a small leak. East throw is limited by the raised gallery.

2026-12-28 • Gabriel picked a barnacle-armoured anchor wielder for the Captain and a gold mask with a halo of cards for the Binder. [Guess] Keep the current base bodies and clips for tonight. Shared mesh parts are attached to individual players’ bones. Alternate wardrobe slots win. The spectral crew remains separate.

2026-12-28 • Combine compatible checked work on chatgpt/sandbox only. Use the [handoff protocol](handover/protocol.md) to keep shared work visible across accounts. Release the Steam party ZIP privately. All classes start with action steering. Preserve the choice when leaving a vendor. [Guess] Distinguish tonight's build as wyrdmark-coop-22 so incompatible older parties do not connect.

2026-12-28 • Include the Glassmere party arenas and entrances in the same playable Steam build. Use wyrdmark-coop-23 to distinguish it from the other agent’s -22 trial. [Guess] F6 in the Yard opens the host's selection. F6–F9 in town replay four local entrance scenes. No forced party-wide cutscene. Keep action aiming in all fights.

2026-12-27 • Gabriel's brief for Glassmere: a towering forest stuck in autumn forever, with a second massive forest high in the sky above it. Winding, easy to get lost in, any path you want. Caves, creeks and abandoned stone houses instead of one open area with trees. Five difficult bosses with phases, perhaps a secret one in a basement, and the faceless queen of the poster last, who stops time for everyone. Design draft, everything else in it is a guess: `specs/glassmere/spec.md`.

2027-01-02 • Glassmere: any three of the five other bosses, the secret spider boss included, open the way to the queen. The sign is the queen in the sky, who turns and looks at you, and all leaves and everything else stop in place. Spec: `specs/glassmere/living-forest.md` LF27 to LF29.

2027-01-02 • Being tried, not decided: in the queen's last phase you fall up into the forest in the sky, as a Final Stand. Gabriel wants to see if it is possible. Trial: LF30.

2027-01-02 • The flip stays. Gabriel, after seeing it: "the flip feels perfect". So the queen's last phase turns the world over and you fall up into the other forest. This replaces "being tried, not decided". See LF30 in `specs/glassmere/living-forest.md`.

2027-01-02 • Gabriel wants the game to move to four spells and a movement ability, instead of twelve buttons. Nothing about how is decided. A first trial, off by default, is in `specs/four-spells/spec.md`. Every rule and number in it is a [Guess]. The twelve-key bar stays until Gabriel has played the trial.

2027-01-02 • Gabriel approved building a rough, playable Stephen's Reiver: a sniper with a Fury Warrior option, rock music and the name Stephen worked in. He exists only in the four-spell trial. Every rule and number is a [Guess], and whether he becomes a real class is not decided. Spec: `specs/stephens-reiver/spec.md`.

2027-01-02 • Gabriel chose the Seer's walking saplings as the next thing to try. They are in the four-spell trial only, from Gabriel's answers of December, with our numbers. Not decided for the real game. Spec: FS14 to FS20 in `specs/four-spells/spec.md`.

2027-01-02 • The first Glassmere boss to build is the Briar Hart. Gabriel: "The deer one interests me the most." A rough version for one player stands in the Rut. Every number is a [Guess]. Spec: `specs/glassmere/briar-hart.md`.

2027-01-02 • Gabriel, after the Briar Hart: "Hell yes. Let's continue". Claude read this as: the other Glassmere bosses too, and chose Nessa of the Gale next (`specs/glassmere/nessa.md`). Gabriel then suggested the orchard boss as the one after her.

2027-01-02 • The boss after Nessa is the Last Orchardist. Gabriel: "move onto the next boss after you are done with that one please! i suggest the orchard boss". Rough version for one player, numbers are [Guess]. Spec: `specs/glassmere/orchardist.md`.
