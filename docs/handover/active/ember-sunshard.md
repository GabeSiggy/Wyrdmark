# Ember Sentence and Sunshard | January 2

Review on [draft #197](https://github.com/GabeSiggy/Wyrdmark/pull/197), chatgpt/ember-sunshard. Originally branched from 42455ac on chatgpt/marrow-forge. The PR base advanced to 2a78c79 in #194 to correct the Reaper outfit budget. Review the combined CI result, since a standalone checkout of this head still includes the earlier Reaper. No merge authorized.

Last tested sword implementation bb0db9cd389c31edcb269867f1033e7637e9e668. Owner approved the grey forms, balanced solar guard and blade, right-side eye and upright stance. Preserve these. Step 3 now equips the baked weapons in the Knight's world and first-person rigs. Separate camera PR #198 supplies the proposed 80 degree default. The test selects that angle explicitly. The other account's level and scenery work is untouched.

[Gallery, five revisions and test commands](../../../specs/first-person-view/sword-shapes/README.md) and [source/rebuild](../../../assets/models/forged-swords.md). Each sword has one surface. Ember uses 43,672 triangles and Sunshard 41,905. Each has compressed 2K runtime maps generated from the 4K bakes. The large local relief files, master maps and movie frames are reproducible and excluded. No private dependencies.

Godot 4.8 Forward+ at 1600x900 and fixed 30 FPS. Both equipped models passed first-person and external mount, scale, budget, independent material and upright guard checks. Repeated after compression. Both Training Yard attacks registered damage, shader flash and cooldown. Reviewed stills and clips in the hall and yard. Local unit suite 2,625 passed before texture compression. Full bash tests/check.sh status lives on the PR. No multiplayer, production FPS claim, boss impact test or Reaper rebake. The dragon brow shades part of the eye, and the two swords retain the Knight's greatsword attack timing with distinct surface and particle responses.

Next verify CI and director feedback. The subsequent separate topic is Stormcaller gloves, living storm crown and Knight starter sword wear. No dungeon edits or merges.
