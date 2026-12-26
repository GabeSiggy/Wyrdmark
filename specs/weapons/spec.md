# Spec: weapons that feel like yours

Draft, 2026-12-25. Gabriel's ask: "Let's work on the weapons now. I want them to feel incredible and unique." \[Guess\] marks a call made without Gabriel.

This is look, sound and feel only. No damage, speed, range or cast time changes.

## Words used here

- **Rune Slate:** the three rune slots you fill with builder abilities and empty with a spender.
- **Trail:** the ribbon of light a weapon leaves in the air behind a swing.
- **Contact:** the moment in a swing when the blade reaches the enemy.

## Requirements

- **W1 Seven weapons, seven ideas.** GIVEN any weapon in the game, THEN it has its own shape, material, trail, hit effect and sounds, so you can tell it apart by silhouette, by movement and by ear. The table below says what each one is.
- **W2 The Rune Slate is carved into the weapon.** WHEN you carve a rune, THEN the next of three runes on your weapon flares white and settles in that rune's colour. WHILE all three are carved, they burn brighter and pulse slowly. WHEN you spend them, THEN they flash and go dark. The pulse is slow and small, so nothing blinks.
- **W3 Trails.** WHEN you swing, THEN the weapon leaves a trail in its own style. The trail starts with the blow and not with the wind-up, and is a round arc at any frame rate. It has no trail while walking around.
- **W4 Blows land.** WHEN a swing hits, THEN the weapon's own hit effect and sound play when the blade gets there, your own swing sticks for a split second, and heavy weapons shake the camera a little more on big hits. The damage itself still lands at once (V20). Damage over time by itself shows no weapon hit. At most 8 hit effects show at once, and hitting a whole pack makes one hit sound.
- **W5 Alive in your hands.** GIVEN a weapon with moving parts, THEN they move: pages, stones and clouds circle it and speed up when you cast, the skull's jaw drops open, the flower opens, the lantern swings on its chain, and the water blade flows.
- **W6 Its own voice.** GIVEN any weapon, THEN it has a swing sound and a hit sound. They replace the class release sound (G3) and stay about as quiet as Gabriel asked for.
- **W7 Swings take turns.** WHEN you attack again and again, THEN the motions change: the Barrow Knight cuts right, left, then up. The Ogham Seer throws, then sweeps the staff. The Stormcaller thrusts the staff, then hurls from the bare hand. \[Guess\]
- **W8 Friends see it too.** GIVEN a friend online, THEN you see their runes, trails and hits.
- **W9 The marks are vow marks.** GIVEN a mark on a weapon or on class gear, THEN it is one of the marks in `specs/hollow-courts/vow-marks.json`, never a Norse letter. (The bosses still carry the old letters until they are remade.)

## The weapons

| Weapon | Idea | Trail | Hit |
| --- | --- | --- | --- |
| Grave glaive (Barrow Knight) | A cracked black blade with a ghost of its old edge around it | Torn green ghost light | Cold wisps |
| Wreck cleaver | Hull plates riveted into a slab, with an anchor hook and a ship's lantern on a chain | Scratches of hot metal | Orange sparks. The heaviest: longest stop, most shake |
| Tide greatsword | A blade of moving water in a gold hilt | A long rippling wave | Drops |
| Living staff (Ogham Seer) | A young tree that holds a seed, circled by three rune stones | Soft green strands | Leaves |
| Witchbone staff | A spine with a horned skull whose jaw opens when it speaks a spell | Violet smoke | Bone chips |
| Unwritten staff | A giant pen nib with three pages around it. The runes write themselves on the pages | Broken strokes of gold ink | Pen strokes |
| Storm staff (Stormcaller) | Horns around three splinters of storm glass, with a thundercloud of its own | Forks of lightning | Sparks |

## Class identity

Touches I1 and I2: each class weapon belongs to that class's fantasy, and the weapons don't need to match. Looks never change power, so I3 to I13 are not touched.

## Design

| Piece | What it does |
| --- | --- |
| `tools/blender/weapons.py` | The seven shapes, their moving bones and glowing materials. `heroes.py` puts them in each class's model. |
| `scripts/models/weapon_look.gd` (`WeaponLook`) + `data/weapons/*.tres` | One file per weapon: colours, trail, weight, moving parts, sounds. Change a number here to change how a weapon feels. |
| `scripts/models/weapon_fx.gd` (`WeaponFx`) | Lights the runes, draws the trail, moves the parts and times the hits. One per `ClassModel`. |
| `scripts/models/weapon_burst.gd` (`WeaponBurst`) | The hit effects and the specks that drift around a weapon. |
| `tools/make_weapon_sounds.py` | Makes the 14 sounds from noise and sine waves, so nothing is licensed. |
| `Feel` | Tells the weapon about each hit and plays its swing sound. |
| `Net.mirror_fx` `weapon_runes`, `weapon_hit` | Send runes and hits to friends (W8). |

## Tasks

1. **WT1** Shapes, runes, trails, hits, motions and sounds for all seven. (W1 to W8) *Built.*
2. **WT2** Later: how to make new appearances (Gabriel, 2026-12-25: "Then we can look through how to make new appearances later").
