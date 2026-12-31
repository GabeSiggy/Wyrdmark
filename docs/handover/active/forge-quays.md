# FD5 • ACTIVE • Glassmere waterfront and Sunken City streets

Gabe wants more Forge pieces to make both zones feel inhabited. [Spec](../../../specs/forge-dressings/spec.md). Based on #150 at 24d4181dda416071771b89b99163cdb0c5a3bdec. Review the expansion after #150. Leave sandbox and any personal drafts untouched.

Open Forge and choose Prop Gallery on a new profile. Find Glassmere on the left and the street props on the right. Middle click to sample, F5 to walk. On an existing profile the palette gains the 20 new objects automatically. A saved gallery and its Starter copy retain their own layout. No map is automatically furnished. These are static decorations and use no third-party assets.

Godot 4.8 headless checks in disposable profiles using sandbox files plus both Forge patches and an imported project cache. Both commands exited 0. The first attempt exceeded the triangle cap for hanging fish and floats. Simplified the lines and reduced tessellation. All 60 cached meshes now pass. Peak 2988 triangles and 3 surfaces. Both faces of a rotated wall tested with shelf, pans and sign. Both classes passed draft integrity. Blender preview of the exported meshes checked. Hardware performance, in-game lighting and live placement by a person remain unverified.

    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=dressings --verify-dressings
    godot --headless --fixed-fps 60 res://tools/creative/workshop.tscn -- --autotest=workshop --forge=glassmere --verify-combat

The separate campaign check does not cover these assets. Full CI pending. Keep this a draft until owner review.
