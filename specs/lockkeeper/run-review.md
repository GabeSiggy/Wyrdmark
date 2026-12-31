# LK17 • Does the Brute give a party a good choice?

**Verdict.** The fight supports the direction. It gives a player a reason to turn their gun away from Senan, then a reason to close for melee. The missing evidence is whether real friends notice that choice in time and can change jobs without a callout. Keep the cap for that test.

## What we could compare

An independent reviewer examined three public gameplay stills, indexed video chapters, creator descriptions and Fatshark design notes. Continuous video was unavailable. No Darktide timings, hit windows or parity claims follow from those sources. No third-party art, code or packs were imported.

| Reference | What to test in the Sluice |
| --- | --- |
| [Hab Dreyko, Hive Scum run](https://www.youtube.com/watch?v=u3QA-jj7i9I) | The creator describes alternating between scans and perimeter defense. Try one friend on the plate and another approaching the wheel. Have them trade jobs after a retreat. Log forced hits during the switch. |
| [Jaba Play, multi-boss chapter at 14:51](https://www.youtube.com/watch?v=GI09oSVJhOk&t=891s) | The chapter lists three simultaneous monsters. Use this as a review prompt for overlap, not a target count. Log how often the Brute hides the lead hand of Senan’s key strike. |
| [Armored enemies](https://gameslantern.com/article/darktide-enemies-list-guide), [bridge crowd](https://images.nvidia.com/aem-dam/Solutions/geforce/news/warhammer-40k-darktide-dlss-reflex-ray-tracing/warhammer-40k-darktide-dlss-ray-tracing-pc-screenshot-006.jpg), [captain and foreground obstruction](https://forums.fatsharkgames.com/t/captain-void-shield-blast-is-one-shotting-damage/108300/6) | Weapons leave the frame. Test whether the helmet and high shoulder bell still identify the protector behind an ally. Compare a stopped frame with the names hidden. |
| [Fatshark enemy design](https://forums.fatsharkgames.com/t/darktide-101-enemy-design-and-prototyping-dev-blog/98452) and [character art](https://forums.fatsharkgames.com/t/darktide-101-enemy-character-art-dev-blog/105178) | Reward an individual response to a priority enemy. The gold links communicate protection. A player can shoot, separate the pack from its protector, or finish the wheel. Check recognition without explaining the mechanic first. |
| [Sound design](https://forums.fatsharkgames.com/t/darktide-101-the-sound-of-darktide-dev-blog/100413) | Future experiment for the audio owner: give the Brute a distinct two-note bronze clank. Compare against the key and water. Keep the visual cue sufficient without sound. |

## Engineering references

Study these in isolation. Keep the current host authority, world collision checks, timers and Godot 4.8 project. No dependency is proposed for LK17.

- [GoHitHurt](https://github.com/wokidoo/GoHitHurt) (MIT). Review the manual query and separation of active attack volumes from passive damage receivers. For a future strike test, log first contact and deduplicate per target for the entire sweep. Its exclusion of other colliders means a separate wall and rail pass remains essential.
- [Godot ShapeCast3D](https://docs.godotengine.org/en/stable/classes/class_shapecast3d.html). Test short sweeps between physics samples at multiple points along a weapon. A translation of the handle alone misses the arc of the head. Compare against the interpolated key and first blocked contact on the existing rail harness.
- [LimboAI](https://github.com/limbonaut/limboai) (MIT). Borrow the idea of inspecting hierarchical states. First record approach, tell, lock, contact and recovery in the current script. Look for multiple enemies committing to the same player within one reaction window. No AI rewrite.
- [Godot Jolt](https://github.com/godot-jolt/godot-jolt). Upstream says the integration is built into Godot from 4.4. The external extension is maintained for fixes. A backend change would confound this comparison.

## Next party review

Run the same group with --no-brute and with the default Version B. Reverse run order for the next group. Record the first player to recognize the links, number of simultaneous attacks, visible escape routes, wheel completion, last melee arrival and any hit whose warning was hidden. Preserve the five-second reward and reject a configuration that leaves no legal response. If the pack hides the key, test a wider approach lane before adding enemies or changing the shared AI.
