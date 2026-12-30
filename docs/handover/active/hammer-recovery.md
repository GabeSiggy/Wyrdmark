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
