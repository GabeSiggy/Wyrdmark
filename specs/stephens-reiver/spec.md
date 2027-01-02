# Stephen's Reiver (rough trial class)

> 2027-01-02. **[Owner]** asked for a sniper class with a Fury Warrior option, rock music, and the name Stephen worked into it. The running joke is an average, "blue" score: not impressive, not the worst. The owner approved building a rough version to try ("yeah get started on that!").
> Everything else here is a **[Guess]** until somebody has played it. There is no finished art: body, guns, mask and band are stand-ins.

## Identity card

- **Who:** Stephen followed the wrong masked band on St Stephen's night, when people went out "hunting the wren", and came back from the fairy hills with a hare mask, a music box and a long gun. He raids the Courts that took him.
- **Reason to exist:** the only class that aims every shot itself. Others get help from a generous crosshair; he doesn't.
- **Plays like:** land shots in a row, crown the enemy, hold your breath, fire. With two guns: get in and stay in.
- **Good at:** one target, far away, from the air. **Bad at:** packs, tight rooms and fog, where he can't see or keep his distance.
- **Group:** brings nothing to others. He is there for damage.

## Try it

Run `Play Four Spells.cmd` and choose **6** for the sniper or **7** for two guns. In the yard, the **gun rack** just ahead on the left swaps between them. There are targets that walk, one that mumbles a spell you can stop, and one frail enough to finish with Last Word.

## Rules

- **SR1 Aim decides.** WHEN he shoots, THEN the shot goes exactly where the crosshair points, up to 70 m, and the first body on the line is hit. Walls stop it. The top quarter of a body is a **weak spot** and takes more.
- **SR2 The stone.** Hold right click to look through the holed stone: things look 2.6 times closer, the mouse gets slower to match, and so do you. A short tap is the hard hit of every class (four-spells FS13).
- **SR3 The row and Fury.** Each hit gives Fury, and more with each hit in a row, up to five. Weak spots give extra. A miss starts the row over, but keeps the Fury. After 3 seconds without a hit Fury drains, so waiting doesn't pay.
- **SR4 The Crown.** Every fifth hit in a row puts a blue crown on that enemy for 15 seconds. Stephen means "crown". There is one crown at a time.
- **SR5 Moth Boots (Shift).** They throw you back, or the way you are moving, and up. You fall slowly for a moment and can aim and shoot on the way down.
- **SR6 Heartseeker.** A short held breath, then a shot through everyone on the line. It spends all Fury, with no minimum. More Fury, more distance, a weak spot and the Crown each make it hit harder. It uses up the Crown. If it hits nobody you keep half the Fury.
- **SR7 His other three.** *Trick Rounds*: the next three hits hold with thorns, burn with bogfire, and break shields with cold iron. *Snapped String*: a shot that stops a cast and gives Fury if it did. *Last Word*: only below a quarter of its health, for huge damage; a kill gives Fury back.
- **SR8 Stephen's Day (Ultimate).** The masked wren band marches round him, small enemies must dance, he attacks faster, and the whole song plays.
- **SR9 Two guns (the Fury Warrior).** Left click is three cuts and a blast from both barrels. Hits given and hits taken build Fury. At full Fury he is **Enraged**: faster, and each hit heals a little. Spending Fury makes the rage last longer. First four: *First Through the Door* (rush and stun), *Ringing Steel* (spin), *Shrug It Off* (blocks the next heavy hit), Last Word. Heartseeker still works, but only up close.
- **SR10 More to choose from.** *Loud Distraction* (a bell small enemies run to) and *You and Me* (you deal more to one enemy, and take more from everyone).
- **SR11 Passives.** *Solid Blue*: normal hits are stronger, critical hits weaker. *Stuck in My Head*: each kill adds an instrument and some speed until the fight ends. *Steady Hands*: standing still makes the next shot stronger. *Fool's Courage*: more Fury below half health.
- **SR12 The song.** One rock loop in four layers: drums, bass, guitar, fiddle. Drums start with the fight. The others come in as he does better, and leave when he doesn't. It is our own tune, and only he hears it.
- **SR13 A trial only.** He is in `ClassData.TRIAL_IDS`, not in `IDS`. So he is in no menu, no save and no class stone, and only a practice start can pick him. The normal game is unchanged.
- **SR14 Stand-ins.** First person: a long gun or two short ones, in the Captain's gloves. On the body: the Knight's armour, a hare mask and the gun.

He says "Blue. Again." when a boss falls and "Still not the worst." when he does.

## First measurements

The bot never misses, so this is the most he can do on a target that stands still. 40 seconds, no critical hits.

| | Damage a second |
| --- | --- |
| Sniper, body shots only | 1,138 |
| Two guns | 784 |
| The other five classes in the four-spell trial | 754 to 1,022 |

The sniper is a little above the rest on purpose: a person misses, and each miss costs the row.

## Questions for whoever plays him

1. Is aiming without help fun, or too hard on moving enemies?
2. Is five in a row the right number for the Crown?
3. Should a miss cost the whole row, or only one step?
4. Does the music get on your nerves? After how long?

## Steps

- [x] SRT1 Rough class, both ways to play, tests.
- [ ] SRT2 Somebody plays him, and the owner decides whether he stays.
- [ ] SRT3 Real art: body, mask, guns and arms. Online play, controller, class stone and saves.

## Not in the trial

Online play, controllers, gear looks for his gun, tutorial. In third person the gun has no shooting motion yet.

## Where it is

Rules for the row: `scripts/combat/shot_row.gd`. What a shot hits: `shot_trace.gd`. Spells: `stephens_reiver_combat.gd`. Numbers: `data/tuning/reiver.tres` (defaults in `reiver_tuning.gd`) and `data/abilities/stephens_reiver/`. Hooks for a class with its own weapon: `fire_weapon()`, `right_button()`, `zoom_now()` and `fall()` in `class_combat.gd`. Song: `reiver_song.gd`, written by `tools/audio/reiver_song.py`. Looks: `scripts/models/reiver_kit.gd`, `wren_band.gd`, `scripts/player/long_gun.gd`. Screen: `scripts/ui/reiver_meter.gd`, `stone_sight.gd`. Tests: `reiver` and `reiver-fury` in `tests/check.sh`.
