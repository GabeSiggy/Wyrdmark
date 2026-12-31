# First-person comparison • review

Updated 2026-12-29 06:09 UTC. Branch chatgpt/first-person-view from chatgpt/sandbox 1c2083b. [FP1 requirements](../../../specs/first-person-view/spec.md). Open a draft PR to sandbox only. Keep campaign fixes and encounter animation changes separate.

Run Launch First Person.cmd with Godot 4.8. Choose 1 for the Knight or 2 for Stormcaller. X switches view, V releases the cursor, Esc > Camera adjusts vertical FOV. The practice launcher uses the existing workshop hook and test saves. As host press F6 then 6. Return with F6. No new external assets, network version or save schema.

The local camera moves between its pivot and existing spring arm. First person hides the local rig only while the camera is current. An original glove and a compressed copy of the carried mesh respond to the rig's swing clock. Assumptions include eye height, independent session settings and a shared prototype grip. This does not implement hand IK, contact-timed damage or a new aim resolver. Check cosmetic swaps and high FOV by hand. Remote rendering, real Steam, comfort, genuine input latency and extended fighting remain human review items.

Godot 4.8 Forward+ captured all five class views after correcting the animation test to use each class's own first move. The Knight entered the gallery through the practice menu and kept the view. The eye-view, eye-start, controls and settings subset passed. The first larger run printed passing groups but the shell lost its place after we edited the runner during that run. See PR for clean rerun. Use bash tests/check.sh eye-view eye-start controls settings and add --eye-photos to the corresponding local Godot test command to write optional frames one folder above the checkout.

Next compare Senan's lower-body cues at close range with the encounter agent. Check ground and line abilities on stairs and against rails before changing aim. Preserve the public build until director approval.
