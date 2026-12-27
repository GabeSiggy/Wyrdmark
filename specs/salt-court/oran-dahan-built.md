# Oran and Dahan as built

The design is in `new-bosses.md`. This page holds only what the design left open. Every line is a **[Guess]**. The numbers are in `data/dungeons/salt_court/bosses/oran.tres` and `dahan.tres`, and in `data/enemies/`.

Try one fight on its own: `godot --path . res://scenes/salt_court_trial.tscn -- --room=oran` (or `--room=dahan`).

## Oran

- Townsfolk never die. At no health they kneel for 20s, and that adds one more weight.
- Each townsperson counts once between two bells, however often you hit them.
- The weights stop making him hit harder at 12 (60%). More weights still turn more townsfolk at the next bell.
- Paying the toll costs a quarter of the health you have now, so it never kills you.
- He stands still for the 12s of Stand Between, so you can get behind him.

## Dahan

- Falling in during the fight costs 35% of your full health. At 35% or less you die. Shields don't help, but a life-saving proc does.
- Falling in outside the fight costs 10% and never kills you.
- You climb out on the roof Dahan is on.
- The Raftman has 1, 2, 2, 3 or 3 ropes for a party of 1 to 5. He pulls a dead player out at half health. With none left he yells "I am all out of rope!".

## How hard they are

Measured with the solo test bot on Normal in Best in slot gear, without god mode. All three classes beat both bosses. The Knight only beats Oran if no hit lands on the townsfolk. Starting gear is about half as strong, so expect to lose with it. Groups were tested for rules only, and with one friend over a real connection (`bash tests/coop_test.sh oran` or `dahan`), not for how hard the fights are.

## Stand-ins until the art comes

Finished files replace these without code: see `art-slots.md`.

Oran is the tidecaller model at 3 m. Dahan is the harpooner at 5 m. Collectors use the barrow wight. Townsfolk, scales, roofs, planks and the raft are simple shapes.
