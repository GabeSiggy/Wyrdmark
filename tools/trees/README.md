# Hawmoor trees

Use [EZ Tree](https://www.eztree.dev/) for new natural trees. Keep trunk twist at zero, vary the seed and species, and review the silhouette from the path. The Oathtree keeps its authored hollow, lantern supports and vow face under an EZ Tree oak crown. The shared Sculpt.tree path also builds Forge thumbnails and saved trees. Pine, birch and alder use the existing names and palettes. The bare option omits the leaf surface.

Generate in a scratch directory outside the repository. Copy grow.mjs there and run these commands.

    npm install --ignore-scripts @dgreenheck/ez-tree@1.1.0 three@0.188.0
    node grow.mjs

From the game root run the following with Godot 4.8, using an absolute path to that directory.

    godot --headless --path . --script tools/trees/bake.gd -- /path/to/scratch

Only our generated geometry is baked. No EZ Tree images or JavaScript ship with the game. The meshes use the existing bark and leaf scans through Sculpt. See assets/scans/SOURCES.md and the adjacent generator license.
