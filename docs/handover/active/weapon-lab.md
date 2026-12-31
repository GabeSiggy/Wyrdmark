# FP15 • REVIEW • Weapon Lab

Gabe requested one combined first-person comparison and more original oversized weapons. Branch chatgpt/weapon-lab extends #158 at 50373576b9e3ff8a38efa59b4db21dd64c9d3f27. This snapshot includes #148, #149, #151, #153, #155–158. Avoid merging overlapping drafts twice. [Spec](../../../specs/first-person-view/weapon-lab.md).

Open Weapon Lab.cmd from an imported Windows Godot 4.8 checkout. Set GODOT to your executable if necessary. Choose 1 for the hammer, 4 for the lighter glaive, M for Hollow Moon or T for Thornwake. Approach the training dummy and hold left click. Turn away mid-swing to compare a miss. Close the game to select a different loadout. Launch normally to exit the experiment.

Preserved the wrist solve and combat clock. Heavier weapons load later, lag more and bind longer on damage. Hold the two-hand offset out of the next swing's starting position. New weapons are original procedural meshes. Local solo appearance only. No new physics solver, physical edge collision, networking or range change. #158 visual gap still applies.

Windows Godot 4.8 Forward+ RTX 4070. Ran bash tests/check.sh lab-moon lab-thorn heavy-hammer heavy-glaive heavy-axe heavy-sword gesture-knight gesture-library gesture-storm gesture-seer gesture-binder gesture-captain keeper-low eye-gait trace-sword. All passed. Repeated both new weapon checks and rendered eye_view after adjusting carry. Menu quit and headless practice startup checked separately. No Steam or manual feel signoff.

Godot AVI movie mode crashed on startup. Used --lab-film with --autotest=knight_contact --fixed-fps 60 and encoded the resulting JPEG sequence at 30 fps. The clip is local only. Next inspect the contact gap on matching host and guest clocks and review grip and head clearance at other FOVs.
