# Hawmoor trees

Use [EZ Tree](https://www.eztree.dev/) for new natural trees. Keep trunk twist at zero, vary the seed and species, and review the silhouette from the path. The Oathtree keeps its authored hollow, lantern supports and vow face under an EZ Tree oak crown. The shared Sculpt.tree path also builds Forge thumbnails and saved trees. Pine, birch and alder use the existing names and palettes. The bare option omits the leaf surface.

Generate in a scratch directory outside the repository. Copy grow.mjs there and run these commands.

    npm install --ignore-scripts @dgreenheck/ez-tree@1.1.0 three@0.188.0
    node grow.mjs

From the game root run the following with Godot 4.8, using an absolute path to that directory.

    godot --headless --path . --script tools/trees/bake.gd -- /path/to/scratch

Only our generated geometry is baked. No EZ Tree images or JavaScript ship with the game. The meshes use the existing bark and leaf scans through Sculpt. See assets/scans/SOURCES.md and the adjacent generator license.

## Marsh skyline

Use the normal Godot 4.8 graphical renderer. From the project root run the following in a disposable worktree. The bake replaces bank0.png through bank2.png, then the import refreshes them.

    godot --path . --windowed --resolution 640x360 res://tools/trees/bank.tscn
    godot --headless --path . --import

The three 4096 by 1024 transparent strips are generated from the local tree meshes. scripts/scenery/hawmoor_trees.gd places them at separate depths. Keep the reeds, shore mesh, mist and moving lights independent. Check both jetty ends and look from the quay before accepting a rebake.

## Old Lanthorn over the bank

    godot --path . --script res://tools/trees/lanthorn.gd
    godot --headless --path . --import

These three masks come from the existing Wispmire boss. Check staff tips and the flame positions after changing poses. The wick coordinates in hawmoor_trees.gd are normalized texture coordinates. From the south jetty, watch for 20 seconds. The middle light stays while the sides vanish in turn. These are scenery only.
