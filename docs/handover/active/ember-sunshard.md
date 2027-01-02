# Ember Sentence and Sunshard | January 2

Characters and weapons account, step 3 of the owner's January audit. Branch chatgpt/ember-sunshard on chatgpt/marrow-forge at 42455ac56aa8987e8a9eb5b8e24007315d5a04d4 (#194). [Draft PR lookup](https://github.com/GabeSiggy/Wyrdmark/pulls?q=head%3Achatgpt%2Fember-sunshard). No merge authorized.

Last locally tested code ff7a23307e2989f50e31a02ceb900dc6fc9abffa for Sunshard, 671505a for unchanged Ember. The owner approved the Reaper route. The owner approved both silhouettes. Sunshard now turns a half revolution about the grip on export so the eyes sit to the right in the player view. Keep the balanced blade and jaw horns. [Still gallery, comparison and exact commands](../../../specs/first-person-view/sword-shapes/README.md). Both original Blender studies share the Reaper's extracted clay helpers. The review fixture loads local GLBs on the Knight without replacing shipped assets.

Godot 4.8 Forward+ at 1600x900, 30 fixed frames per second. Both first-person and world mounts passed on both swords, 2.28 m and 2.32 m. Checked front, side, joint, tip and player view in Senan's hall. Both training-yard runs registered damage. Dungeon contact, multiplayer, performance, regenerated Reaper and production materials untested. See GitHub for full CI status. The optional local models and capture frames regenerate from the scripts, no private inputs required.

Rechecked the balanced Sunshard at rest and in motion. The weapon crosses center on the cut and recovery. The socket is hard to see in grey. Check its internal glow after shading. Repeated both Godot runs after the flip, including the training hit. Finish Ember first and Sunshard second on this branch. Each needs game topology, 4K source bakes, distinct movement and a repeat of the visual checks. No change to combat or dungeon code. Hands and first weapons follow separately.

The PR base advanced to 2a78c79 in #194 after V45 flagged the earlier Knight mesh. Review the combined PR check against that base. This branch alone still contains the earlier Reaper until the dependency lands. No merge authorized.
