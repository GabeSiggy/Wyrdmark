# The Drowned Bell | Salt Court

Run `python tools/blender/gate_saltgrave.py` from the repo root with Blender Python, then pass the four gate_saltgrave GLBs to `python tools/share_scans.py`. Import in Godot 4.8. The casting hangs at 7.28 m over the existing 3 × 6 m stair opening, 3 m deep. Two candle baskets and the vault use three light sockets. The steps remain visual scenery behind the existing travel trigger.

[Approach](bell-square.jpg) · [Cast bronze and chains](bell-detail.jpg) · [Vault](bell-stairs.jpg)

The normal gate is 60,322 triangles. Each add-on keeps the origin and adds to the preceding silhouette. The isolated camera test enabled has_marks on its preview instance. Live Hawmoor keeps Salt Court on Normal until it supports Marks.

| Preview | Change |
| --- | --- |
| [Normal](bell-tier0.jpg) | Bronze, stone and candlelight |
| [Mark 1](bell-tier1.jpg) | Pier flames and red seals |
| [Mark 4](bell-tier4.jpg) | Flanking iron thorns and hanging weights |
| [Mark 7](bell-tier7.jpg) | Crown of spines and glowing inner arc |

These use the existing scan materials. A custom 4K close-up bake, the mountain trail and the distant whale remain separate work.

# The Last Ferry | normal entrance study

## Landing pass • H26–H31
Keep the boarding lane clear. Darken only this pond, scatter a narrow uneven fringe of wet stones and low reeds, and grow moss on the moving hull. Keep the original swinging pivot and single lamp. Check at walking height and from the square.

1. Build the fixed jetty with a clear 2.6 by 6.6 m footprint. Set the first board flush with the path. Keep the centre of the rail open at the far end.
2. Sweep the strakes up at each end. Keep the benches, oars and rope to the sides. Use the crooked lantern as the tallest point.
3. Keep the 10 m hull along local Blender Y. Turn the object across the pond. Parent light_prow to move_boat so the lamp travels with the hull. The game supplies the light, water, mist and rocking.
4. From the repository root run `python tools/blender/gate_wispmire.py` with bpy 5.3, then `python tools/share_scans.py assets/models/hawmoor/gate_wispmire.glb`. Import with Godot 4.8. This pass projects UVs in metres and shares the existing rough wood, plank, linen, bronze and mossy stone scans. The hull and jetty together have 33,668 triangles. Use the fixed random seed for growth, keeping moss away from the centre opening. The custom close-range 4K surface pass is still outstanding.
5. Check the entrance in Hawmoor from the square, the start of the path and beside the lantern. Watch for a blocked boarding lane and for light slipping off the cage. The boat rests at local X 0 and Z -1.945. Its height varies slightly around -0.12 m. The shoreline uses an elliptical belt of stones and sedges with gaps beside the boardwalk and hull. Only this pond reduces the water shader reflection factor.

[Previous stand-in](../requests/hawmoor-entrances-reference/ferry-four-looks.jpg)

![Across the square](town-square.jpg)
![First step](town-landing.jpg)
![Lantern](town-lamp.jpg)
