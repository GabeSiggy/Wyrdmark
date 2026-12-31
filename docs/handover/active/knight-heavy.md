# FP11 • REVIEW • 2026-12-30

Player owner, chatgpt/knight-heavy from #153 e66ed1e163c113803427f13efb1e372fb684e9b7. [Spec](../../../specs/first-person-view/heavy.md). Gabe prefers heavy alternatives if no shield is planned. No shield equipment requirement found. Try --first-person and one --heavy=hammer, --heavy=axe, --heavy=glaive or --heavy=sword. Drop the flag for the original.

Used the #154 reuse audit at d1f55eb. Keep the current two socket rigs and Godot queries. No identified solver problem. No copied game assets. The initial low grip hid the left hand. Raised the carry and retested. Godot 4.8, Forward+, Windows RTX 4070, 1280×720. Four rendered eye_view runs passed. Headless bash tests/check.sh heavy-hammer heavy-axe heavy-glaive heavy-sword knight-contact keeper-low passed. Hammer reported 20 mm minimum estimated cuff clearance and under 0.001 mm lower socket drift at 299 samples.

The combo test measures the common shaft axis against the reticle. It cannot prove hammer face, axe edge or fingers hit or clear the world. Original timing and damage remain. Review weight, UI overlap, projected reach and world sweeps before any default change. ESO Uppercut and Follow Up descriptions informed the idea of a loaded strike. No frame-by-frame ESO capture was available.
