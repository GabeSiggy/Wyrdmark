# Dorcha, the Black Mare: a rough fight you can play

> 2027-01-02. The idea is from [bosses.md](bosses.md). That she came first was Claude's choice while the owner was away. Every rule and number here is a **[Guess]** until the owner has played it.

![On her back](layout/dorcha-ride.jpg)

## What the player gets

A black horse out of the bog, 2.6 m at the shoulder, with a mane of water weed. Her mane catches you, and she gallops off with you on her back.

**One rule explains most of it:** on her back, she runs where you look. Look at a standing stone and she crashes into it.

## Try it

- **On Windows:** run `Fight Dorcha.cmd` and pick a class. You start on the path to her room.
- **Without the script:** `godot --path . res://prototypes/wispmire/marsh.tscn -- --autotest=marsh --first-person --at=gallop --class=barrow_knight`

If you die, you stand up at the start after 3 seconds and she waits again.

![She waits in the Gallop](layout/dorcha.jpg)

## Rules

- **DM1 The room.** The Gallop: shallow water, 53 m across, with eight standing stones in a ring. She waits in the middle.
- **DM2 Hooves and kick.** She rears and strikes in front of her. WHEN you stay behind her for 2 seconds, THEN she kicks you away.
- **DM3 Run down.** She lowers her head and paws the water for 1.5 seconds, then runs in a straight line. A late step aside is enough.
- **DM4 Shelter.** GIVEN you stand behind a stone, WHEN she runs at you, THEN she shies and stops. The stone stays.
- **DM5 The mane.** She swings her neck for 1.6 seconds. WHEN you are in front of her within 10 m at the end, THEN you are on her back. You can still hit and cast there.
- **DM6 Into a stone.** She turns to where you look. WHEN she hits a stone, THEN it breaks, you land beside her, she is stunned for 5 seconds and takes 30% more damage.
- **DM7 Reins.** WHEN you hold the key to walk back for 1.2 seconds, THEN she throws you off for 10% of your health. So you can always get off, also with no stones left.
- **DM8 The dive.** WHEN she reaches the edge with you, or after 8 seconds, THEN she dives and you lose 35% of your health.
- **DM9 The fog (65 to 30%).** She vanishes and nobody sees further than 15 m. You hear her hooves walk round you and see rings in the water. Then the water boils in one place, two pale eyes light up, and she comes. Twice. After that she fights for a while and goes again.
- **DM10 The deep (30 to 0%).** The outer water drops away. Only the middle, 30 m across, can be stood in. Stand outside for 1.4 seconds and you lose 8% and are back in the middle. Now the mane finds you wherever you stand.
- **DM11 Her great lamp** lights when she falls. Her vow breaks, and the queen loses the health it gave her (OM8).
- **DM12 After a death** everything is as it was, and all stones stand again.
- **Feat, Well Ridden:** ride her at least once and never let her dive with you. It only says so for now.

**The choice in it:** there are eight stones. Each stun uses one up, and a standing stone is also your cover in the fog and your way off her back at the end.

Numbers: `data/dungeons/wispmire/bosses/dorcha.tres`.

## First measurements

A test player with the best gear that steps aside and steers at the nearest stone. It isn't a person, so this only shows that the fight can be won.

| Class | Won after | Deaths | Lowest health |
| --- | --- | --- | --- |
| Stormcaller | 3:10 | 0 | 58% |
| Barrow Knight | 3:21 | 0 | 88% |
| Ogham Seer | 5:31 | 0 | 70% |

Not measured: the Wreck Captain, the Grief Binder, and starting gear. With the best gear she may be too easy.

## What is different from bosses.md

| There | Here, and why |
| --- | --- |
| 190,000 health | 130,000, like the other first versions |
| She runs twice, from two sides | Twice, from wherever she has walked to, or you could count on it |
| Nothing about shelter | A stone stops her run, so the stones matter in every part |

## Still rough

- One player only.
- **Not checked by a person:** whether the ride feels good or makes you dizzy. That is the first thing to look at. She is also black on black water: her eyes and her name bar may not be enough to see her by.
- Her body is made by script. ChatGPT can replace it: `scripts/models/mare_model.gd` lists every move she needs.
- No music and no loot.

## Where it is

The fight: `scripts/bosses/dorcha.gd`. The stones: `scripts/dungeon/wispmire/mare_stone.gd`. Sounds, all our own: `tools/audio/mare_sounds.py`. Tests: `dorcha` and `marsh` in `tests/check.sh`.
