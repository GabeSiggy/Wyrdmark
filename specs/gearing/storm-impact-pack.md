# Stormcaller crowd test

- Hide ordinary combatant plates and health in the target panel. Keep heavy health overhead. A wide top bar should track the engaged boss independently of aim. Keep cast warnings.
- Give connected slams a single weighty sound and short camera impulse, with brief stagger on ordinary foes. Preserve damage.
- Reward sustained blade hits with healing and precise long-range wand shots with faster charge.
- Replay the same eight Wreckers and two Tidecallers with all three equipped starts in the solo Ring Street trial. Check actual damage events. No changes to normal spawns or saves.

## Run it

Open Stormcaller Gear.cmd with Godot 4.8 stable. Select a weapon and encounter 2 for the pack. Encounter 1 retains the original route. The ten-enemy formation replaces only The Streets 8 in a disposable offline trial.

- Hammer retains its 0.58 s contact, with a longer lift, faster descent, recoil, one synthesized low strike and a brief vertical camera impulse. Respect the sound and shake switches. Eligible ordinary survivors stagger for 0.42 s. Elite and boss immunity to this stagger are separate from Soaked interrupts.
- Completing a four-cut chain restores 7.5% maximum health before healing modifiers, capped at full. A full unspent chain cannot repeat the heal on each hit.
- The wand gains two charges for a hit from at least 12 m when the camera ray passes within 0.34 m of target center. Other hits grant one, capped at three.

## Automated comparison

Use the [weapon replay](storm-weapons.md) with --autotest=storm_pack in place of --autotest=storm_weapons. At 15 fixed fps, walk forward, shield, Drench, Tidal Surge, follow the weapon loop. Blades also activate Rain Ward and Maelstrom. Count distinct enemy IDs per damage timestamp. Failed clears and missing weapon triggers fail the run.
