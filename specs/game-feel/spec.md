# Spec: game feel

Draft, 2026-12-20. Item 2 of the lead-designer list Gabriel approved: "game feel before content". Gabriel's own ask: "when you jump, you can change momentum and that feels bad. I want it to feel like WoW." \[Guess\] marks a call made without Gabriel.

## Words used here

- **Air control:** how much you can steer while in the air.
- **Hit stop:** the target freezes for a split second when a hit lands, so the hit feels solid.
- **Screen shake:** the camera jitters for a moment on a big hit.

## Requirements

- **G1 WoW-style jumps.** GIVEN you jump or step off a ledge, WHEN you are in the air, THEN you keep the sideways speed you had when you left the ground until you land: pressing other keys doesn't steer you, and letting go doesn't stop you. Turning the camera still turns your character. `air_control` in `combat_tuning.tres` (0 = WoW, 1 = full steering).
- **G2 Hits feel solid.** GIVEN your hit lands on an enemy, THEN its model freezes for a moment and swells slightly (longer and bigger for crits and spenders); WHEN you land a crit or spender, or lose a big chunk of health, THEN the camera shakes a little. Shake can be turned off (`shake_enabled`) for players who get motion sick.
- **G3 Sound.** GIVEN anything below happens, THEN it makes a sound: your hits (one per damage school), crits, getting hurt (only for hits over 3% of your health), starting a cast, each weapon's swing and hit (weapons spec W6, which replaces the class release sounds), and boss tells (a horn before Harpoon Volley, Hullsmash, Unwritten Blade and Tidal Crown, a rising rush for Devour, a boom for slams, a whoosh for thrown harpoons and wreckage). The first sounds are made in code by `tools/make_sounds.py`, so there are no licences to worry about. Real recordings can replace any file later, keeping the name. Cast sounds stay clearly quieter than hits (Gabriel, 2026-12-24: he likes them, but they were far too loud).
- **G4 Attack animations.** GIVEN any character attacks or casts, THEN its model moves: player classes hold a casting pose and swing, throw or thrust on release; trash and bosses swing on auto attacks and wind up their specials (models spec V5 to V12).
- **G5 Numbers are data.** All feel numbers (freeze times, pop, shake, volumes) live in `data/tuning/feel_tuning.tres`.

## Design

| Piece | What it does |
| --- | --- |
| `scripts/player/air_motion.gd` (`AirMotion`) | Pure rule for G1, unit tested. |
| `Player._physics_process` | Remembers your ground speed each frame; in the air it uses `AirMotion` instead of your keys. |
| `scripts/feel/feel.gd` (`Feel`) | One per local player. Listens to `dealt_damage`, `ability_used` and `damaged`, plays sounds, triggers hit stop and shakes the camera. Combat code doesn't know it exists. |
| `scripts/feel/sfx.gd` (`Sfx`) | Plays a one-shot 3D sound by name from `assets/sounds/`. |
| `CharacterModel.hit_react()` | The freeze and pop for G2. |
| `scripts/feel/feel_tuning.gd` + `data/tuning/feel_tuning.tres` | G5. |

## Tasks

1. **GT1** WoW-style jumps. (G1)
2. **GT2** Hit stop, pop and screen shake. (G2, G5)
3. **GT3** Generated sounds and where they play. (G3)
4. **GT4** Attack animations: done by the models spec (VT1 to VT3). (G4)
5. **GT5** Later: a settings menu switch for shake, and music. (Volume is done: settings spec S27.)

## Open questions

1. ~~Any air control at all?~~ **Answered (Gabriel, 2026-12-20): none, like WoW.**
2. ~~Generated sounds or a free sound pack?~~ **Answered (Gabriel, 2026-12-20): use the generated sounds for now.**
