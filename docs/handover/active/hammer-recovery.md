# FP19 Hammer recovery

Branch `chatgpt/hammer-recovery` builds on c00d8c0 (#166). Solo Weapon Lab
hammer preview only. No damage, timing, camera or multiplayer changes.

The grip descends as rotation slows after impact. The gloves follow the haft
axis with a wrist bend limit. The socket compensates for palm rotation so the
cap stays on its existing path at impact.

Godot 4.8 Forward+ at 1280x720, fixed 60 Hz, knight_contact passed. Two samples
in the 0.50–0.55 s window showed both wrists, head center and pommel below
the viewport. Peak sampled wrist bend was 36.87 degrees. All 18 targeted
tests passed across wide cuts, heavy weapons, traces, gestures, gait and keeper-low.

Review option 1 in Weapon Lab with a held chain and a release after hit three.
The upper sleeve seam remains visible during the lift. The arm rig still uses
an approximate shoulder and the prior projected combat reach remains in place.
Local comparison video Hammer-Recovery-Comparison.mp4 is optional and outside Git.

## Shoulder carry after db95eca

The first-person wall footage at 88–90 seconds shows the grip arriving from
the edge before the hammer head. The side view at 3–5 seconds shows the body
turning into the swing. Keep that preparation and the low return. Preserve
the game's continuous cleave and one hit per enemy. Avoid copying the abrupt
wall stop into enemy contact.

Hammer-Tuck22.mp4 and Hammer-Elbows-Slow.mp4 are intermediate local renders.
The headless suite passed but four elbow samples entered the central region
in the rendered reverse cut. Adjusted the horizontal palm bias afterward.
The short windowed check reached the overhead without another intrusion.
Greatsword and Thornwake now share the experimental arm solve in wide cuts.
The walking blend uses horizontal velocity and affects the first-person
primary weapon. The captain's pistol stays in the left hand. The knight
also rests closer to the chest. Allow the left arm to cross on overheads.
Keep monitoring wrist flips, cuff separation and unwanted elbow crossings.
The current delivery is a source preview, with no packaged build update.

The 18 targeted checks passed. After a final 5.5 cm adjustment to the sword
overhead, wide-hammer, wide-sword and lab-thorn passed again. Both rendered
combos passed with zero failures and correct multi-target order. The local
Shoulder-Carry.mp4 compares these two runs. Other classes need visual review.

1. To reproduce, run tests/check.sh with wide-hammer and wide-sword. Repeat both using
   the training yard with --lab-film --contact-trace --impact-nod at 1280x720
   and fixed 60 fps. Archive each .godot/fp16 sequence before the next run.
2. Check both directions, transitions, overhead drop, release, miss, wall
   and multi-target order. Inspect individual frames for cuff and sleeve
   clipping. Centerline clearance alone cannot prove mesh separation.
3. Review axe and Hollow Moon next. Separate glaive cuts from thrusts before
   transferring the motion. Keep thrust aim and ranged casts independent.
4. Record leaf sword, captain, staff, seer and binder at normal speed and
   slow motion. Check grip, readability, movement and hit timing per class
   before extending any of these changes beyond the solo lab.
