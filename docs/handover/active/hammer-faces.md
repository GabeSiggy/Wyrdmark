# FP18 • REVIEW

Player owner on chatgpt/hammer-faces from #165 a95adad4a1d927d8769c071e827b8e206c266589. [Spec](../../../specs/first-person-view/hammer-faces.md). Gabe requested left, right and lower plate contact. Choose 1 in Weapon Lab.cmd. The Knight pose and solo sweep use the same steel cap dimensions and rotation. Damage projects the moving face centre along the existing melee range, with a 10 cm allowance. The rig retains its cosmetic hit response. No multiplayer or balance change outside solo practice.

Godot 4.8 Forward+ at 60 Hz, Windows RTX 4070. Wide hammer and sword, original contact, gesture, gait and keeper checks passed. The first overhead let damage fire while the head was still too flat. Gated on downward rotation. Measured leading normal X values -0.668 and +0.638 on dummy contact. Overhead Y was -0.918 with X near zero. The first three hit ticks were 218, 260 and 307. Two dummies were hit once each in right-left then left-right order. Local clips Knight-Face-Contact.mp4 and Hammer-Faces-Slow.mp4.

The uncompressed cap trace still estimates a 0.51–0.73 m gap on the lone dummy. This is projected contact, not exact mesh collision. Review closer-range contact and seat the camera against the party model before considering live melee changes.
