# Choosing tools for Wyrdmark

Before building a new system, check the relevant row below. Run the [reuse workflow](../.agents/skills/wyrdmark-reuse/SKILL.md) directly if the client cannot discover it. Use the [earlier comparison](https://github.com/GabeSiggy/Wyrdmark/blob/898e4da3cf89c73fe0648e19e96ac56e0bbda697/docs/handover/active/reuse-tools.md) to recover the experiments. Check current upstream documentation before adopting versions. A candidate here does not imply installation.

| Problem | Start here | Evidence for a change |
| --- | --- | --- |
| Combat and movement | Godot movement, shape and ray queries. Compare built-in [Jolt](https://github.com/jrouwe/JoltPhysics) in a disposable project copy. Use [GoHitHurt](https://github.com/wokidoo/GoHitHurt) as a reference for separating sources and receivers. | Same seed, class, position, input and physics ticks. Check eye, blade, first world hit, valid target, one damage event and recovery. Reject cover leaks or double hits. Record the resolved backend. |
| Navigation | [Recast](https://github.com/recastnavigation/recastnavigation) through Godot and the existing WalkMap and WalkPath. | Measure route endpoint error, actual capsule clearance and steering. Replay in the real room. A partial route or too-small bake radius can explain a failure without a solver change. |
| Crowds and bosses | Existing encounter scripts and threat selection. Compare [LimboAI](https://github.com/limbonaut/limboai) for ordinary packs if inspection or coordination is inadequate. | Count concurrent commitments, idle seconds and offscreen hits. Retain authored boss timing, authority and party scaling. |
| Glassmere and Forge | Reuse palette prototypes, Sculpt and [EZ Tree](../tools/trees/README.md). Try [Terrain3D](https://github.com/TokisanGames/Terrain3D) for an outdoor heightfield, [Voxel Tools](https://github.com/Zylann/godot_voxel) only for actual volumetric editing. | Compare the same landmark and traversal. Check frame time, draw calls, memory, collision, paths and save round trip on a disposable map. Keep authored interiors and existing draft formats. |
| Readable effects | Existing Fx, zone indicators and particles. Trial [Effekseer](https://github.com/effekseer/EffekseerForGodot4) if a specific effect or authoring requirement remains unmet. | Compare at eye height against wet stone in a busy party. Measure frame cost and tell visibility. Keep damage independent. Check Linux headless and Windows export before adoption. |
| Art and capture | Original Blender sources, generated meshes, Godot import and actual Forward+ view. Use available visual or sound tools for original material with known rights. | Match camera, scale, pose and lighting. Label concept, mesh preview, scripted gameplay, first-person proxy, replay speed and assists accurately. Compare target hardware separately. |
| Planning and review | Repo skills, pstack engineering principles and gstack questions when available. Use GitHub for live scope, checks, artifacts and handoffs. | Before adopting a workflow, show a resolved defect or time saved and keep a direct fallback. Use valid capabilities in the current account. |

## Repeat the review

Run `python3 tools/review/reuse.py` for all topics, or `python3 tools/review/reuse.py --base <commit>` for local and committed changes since a known branch point. The script inspects tracked paths in Git and works with a sparse checkout. It recommends investigations without downloading code, updating a project or approving changes.

Pick one question per comparison. Keep the control. Try a built-in or already owned path first, then an isolated alternative. Record actual results including failures, the decision, owner, next trigger and how to undo the trial. Repeat on a related feature, engine or dependency change, failed test or playtest report. Stop repeating a resolved comparison without new evidence. This is a review loop on demand, with no background service.

Use official upstream sources. Before importing external code verify its license and dependencies, pin a version, document attribution, test removal, check exports and review the cost with the owner if it changes the product or release path. Art and audio remain original or documented CC0. No supplied research packs. Never upload private assets for analysis without authorization.

## First measured review

[Campaign stops, five simultaneous lightning effects and follow-up queue](reuse-audit-2026-12-30.md). Keep observations tied to the named snapshot. Repeat the relevant probe on newer branches before acting.
